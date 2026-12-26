#!/usr/bin/env python3
"""Export, deterministically package, and headless-Chromium-smoke-test the single-threaded Web build."""

from __future__ import annotations

import argparse
import base64
import functools
import http.server
import json
import os
import re
import shutil
import signal
import socket
import struct
import subprocess
import tempfile
import threading
import time
import urllib.request
import zipfile
from datetime import UTC, datetime
from http.client import HTTPException
from pathlib import Path
from typing import ClassVar

if __package__:
    from . import rehearse_packaged_desktop as desktop
else:
    import rehearse_packaged_desktop as desktop

ROOT = Path(__file__).resolve().parents[1]
GODOT_VERSION = "4.8-stable"
TEMPLATE_DIR_VERSION = "4.8.stable"
GODOT_LINUX_URL = (
    f"https://github.com/godotengine/godot/releases/download/{GODOT_VERSION}/"
    f"Godot_v{GODOT_VERSION}_linux.x86_64.zip"
)
GODOT_LINUX_ZIP_SHA512 = (
    "3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b"
)
GODOT_BIN_SHA512 = (
    "6d85ecb672228d38d829077729121e6f353bc1fefba60009524afcb833093b4a1f73ff27de118998f82fc2ae1c5a718fbfce3493f61ff1ac277c3714dcee7ee7"
)
TEMPLATES_URL = (
    f"https://github.com/godotengine/godot/releases/download/{GODOT_VERSION}/"
    f"Godot_v{GODOT_VERSION}_export_templates.tpz"
)
TEMPLATES_TPZ_SHA512 = (
    "1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307"
)
# Pinned from Godot 4.8-stable official export_templates.tpz (verified on extraction).
WEB_TEMPLATE_SHA512 = (
    "599a58ae0d190d395eac4daafb2ad0b769bafb575c9b57ed9eeff2a4af9f73212348585181dfc5f7305bbd3d1939c29d0155860a5054b8a15b658ffea14292fe"
)

VALID_TRIALS = (
    "switch_belt",
    "open_belt",
    "loading_bay",
    "handoff",
    "power_steal",
    "tree_cup_spring",
    "tree_cup_plain",
    "truck_chase",
    "last_post",
    "original",
)
ERROR_MARKERS = (
    "ERROR:",
    "SCRIPT ERROR:",
    "Parse Error:",
    "Failed to load script",
    "ObjectDB instances were leaked",
    "cannot be sampled",
)


def sha512(path: Path) -> str:
    return desktop.digest(path, "sha512")


def _download_verified(url: str, dst: Path, expected_sha512: str) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=dst.parent) as td:
        tmp = Path(td) / dst.name
        subprocess.run(
            ["curl", "--proto", "=https", "--proto-redir", "=https", "--retry", "3", "-fsSL", "-o", str(tmp), url],
            check=True,
        )
        got = sha512(tmp)
        if got != expected_sha512:
            raise RuntimeError(f"SHA-512 mismatch for {dst.name}: got {got}")
        tmp.replace(dst)


def ensure_godot_and_web_template(godot_bin: Path, templates_dir: Path, work: Path) -> None:
    if not godot_bin.is_file() or sha512(godot_bin) != GODOT_BIN_SHA512:
        zip_path = work / f"Godot_v{GODOT_VERSION}_linux.x86_64.zip"
        _download_verified(GODOT_LINUX_URL, zip_path, GODOT_LINUX_ZIP_SHA512)
        godot_bin.parent.mkdir(parents=True, exist_ok=True)
        with zipfile.ZipFile(zip_path) as z:
            name = f"Godot_v{GODOT_VERSION}_linux.x86_64"
            with z.open(name) as src, godot_bin.open("wb") as out:
                shutil.copyfileobj(src, out)
        godot_bin.chmod(0o755)
        if sha512(godot_bin) != GODOT_BIN_SHA512:
            raise RuntimeError("Extracted Godot binary SHA-512 mismatch")

    if not WEB_TEMPLATE_SHA512:
        raise RuntimeError("WEB_TEMPLATE_SHA512 must be pinned")
    web_tpl = templates_dir / "web_nothreads_release.zip"
    if not web_tpl.is_file() or sha512(web_tpl) != WEB_TEMPLATE_SHA512:
        tpz_path = work / f"Godot_v{GODOT_VERSION}_export_templates.tpz"
        _download_verified(TEMPLATES_URL, tpz_path, TEMPLATES_TPZ_SHA512)
        templates_dir.mkdir(parents=True, exist_ok=True)
        with zipfile.ZipFile(tpz_path) as z:
            for member in ("web_nothreads_release.zip", "web_nothreads_debug.zip", "version.txt"):
                with z.open("templates/" + member) as src, (templates_dir / member).open("wb") as out:
                    shutil.copyfileobj(src, out)
    if sha512(web_tpl) != WEB_TEMPLATE_SHA512:
        raise RuntimeError(f"web_nothreads_release.zip SHA-512 mismatch: got {sha512(web_tpl)}")


def inject_trial_bridge(html: str) -> str:
    """Inject a strictly allowlisted ?trial=<slug> query bridge into Godot's index.html."""
    if "WAA_TRIAL_BRIDGE" in html:
        return html
    allow_js = json.dumps(list(VALID_TRIALS))
    helper = (
        f"// WAA_TRIAL_BRIDGE\n"
        f"const _waaAllowedTrials = new Set({allow_js});\n"
        f"const _waaTrial = (new URLSearchParams(window.location.search).get('trial') || '').trim().toLowerCase();\n"
        f"const _waaArgs = _waaAllowedTrials.has(_waaTrial) ? ['--', '--trial=' + _waaTrial] : [];\n"
    )
    updated, count = re.subn(
        r"(engine\.startGame\(\{)",
        helper + r"\1\n\t\t\t\targs: _waaArgs,",
        html,
        count=1,
    )
    if count != 1:
        raise RuntimeError("Could not locate engine.startGame({ in exported index.html")
    return updated


def check_bundle_clean(stage: Path) -> None:
    for path in stage.rglob("*"):
        rel = path.relative_to(stage).as_posix().lower()
        if "archive-2000" in rel or "frodo.exe" in rel or path.suffix.lower() in {".exe", ".cpp", ".h", ".dll", ".so"}:
            raise RuntimeError(f"Prohibited member in web bundle: {rel}")


class _QuietHandler(http.server.SimpleHTTPRequestHandler):
    status_log: ClassVar[list[tuple[str, int]]] = []

    def log_message(self, format: str, *args) -> None:
        pass

    def send_response(self, code: int, message: str | None = None) -> None:
        self.status_log.append((self.path.split("?", 1)[0], code))
        super().send_response(code, message)


def _find_chromium() -> str | None:
    for candidate in ("chromium", "chromium-browser", "google-chrome"):
        found = shutil.which(candidate)
        if found:
            return found
    return None


class _MinimalCDP:
    """Tiny stdlib RFC 6455 WebSocket client for Chrome DevTools Protocol."""

    def __init__(self, ws_url: str) -> None:
        without = ws_url.removeprefix("ws://")
        host_port, path = without.split("/", 1)
        host, port_s = host_port.split(":", 1)
        self.sock = socket.create_connection((host, int(port_s)), timeout=15)
        self.sock.settimeout(1.0)
        key = base64.b64encode(os.urandom(16)).decode("ascii")
        req = (
            f"GET /{path} HTTP/1.1\r\n"
            f"Host: {host_port}\r\n"
            f"Upgrade: websocket\r\n"
            f"Connection: Upgrade\r\n"
            f"Sec-WebSocket-Key: {key}\r\n"
            f"Sec-WebSocket-Version: 13\r\n\r\n"
        )
        self.sock.sendall(req.encode("ascii"))
        buf = b""
        while b"\r\n\r\n" not in buf:
            chunk = self.sock.recv(4096)
            if not chunk:
                raise RuntimeError("CDP handshake closed early")
            buf += chunk
        header, self._buf = buf.split(b"\r\n\r\n", 1)
        if b"101" not in header.split(b"\r\n", 1)[0]:
            raise RuntimeError(f"CDP handshake failed: {header!r}")
        self._next_id = 1

    def close(self) -> None:
        try:
            self.sock.close()
        except OSError:
            pass

    def _recv_exact(self, n: int) -> bytes:
        while len(self._buf) < n:
            chunk = self.sock.recv(65536)
            if not chunk:
                raise EOFError("CDP socket closed")
            self._buf += chunk
        data, self._buf = self._buf[:n], self._buf[n:]
        return data

    def send_cmd(self, method: str, params: dict | None = None) -> int:
        cid = self._next_id
        self._next_id += 1
        payload = json.dumps({"id": cid, "method": method, "params": params or {}}).encode("utf-8")
        mask = os.urandom(4)
        header = bytearray([0x81])
        length = len(payload)
        if length < 126:
            header.append(0x80 | length)
        elif length < 65536:
            header.append(0x80 | 126)
            header.extend(struct.pack("!H", length))
        else:
            header.append(0x80 | 127)
            header.extend(struct.pack("!Q", length))
        header.extend(mask)
        masked = bytes(b ^ mask[i % 4] for i, b in enumerate(payload))
        self.sock.sendall(bytes(header) + masked)
        return cid

    def recv_json(self) -> dict | None:
        try:
            first2 = self._recv_exact(2)
        except TimeoutError:
            return None
        opcode = first2[0] & 0x0F
        masked = bool(first2[1] & 0x80)
        length = first2[1] & 0x7F
        if length == 126:
            length = struct.unpack("!H", self._recv_exact(2))[0]
        elif length == 127:
            length = struct.unpack("!Q", self._recv_exact(8))[0]
        mask = self._recv_exact(4) if masked else b""
        data = self._recv_exact(length)
        if masked:
            data = bytes(b ^ mask[i % 4] for i, b in enumerate(data))
        if opcode == 0x8:
            raise EOFError("CDP closed by peer")
        if opcode == 0x9:
            # Ignore ping cleanly by continuing.
            return None
        if opcode != 0x1:
            return None
        return json.loads(data.decode("utf-8", errors="replace"))


def _free_port() -> int:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return int(s.getsockname()[1])


def _tail_file(path: Path, max_lines: int = 12) -> str:
    if not path.is_file():
        return ""
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    return "\n".join(lines[-max_lines:])


def _stop_browser(proc: subprocess.Popen) -> None:
    """Stop our browser session without assuming POSIX process groups on Windows."""
    kill_group = getattr(os, "killpg", None)

    def stop(force: bool) -> None:
        if kill_group is not None:
            try:
                kill_group(proc.pid, signal.SIGKILL if force else signal.SIGTERM)
                return
            except OSError:
                pass
        if proc.poll() is None:
            if force:
                proc.kill()
            else:
                proc.terminate()

    stop(False)
    try:
        proc.wait(timeout=5)
    except subprocess.TimeoutExpired:
        stop(True)
        proc.wait(timeout=5)


def _smoke_url_in_chromium(
    chrome: str,
    url: str,
    timeout_s: float = 45.0,
    readiness_s: float = 45.0,
    retries: int = 1,
) -> dict:
    last_error: Exception | None = None
    for attempt in range(retries + 1):
        cdp_port = _free_port()
        console_lines: list[str] = []
        exceptions: list[str] = []
        bad_logs: list[str] = []
        canvas_ok = False
        engine_started = False
        ws_url = ""
        try:
            with tempfile.TemporaryDirectory(prefix="waa-cdp-", ignore_cleanup_errors=True) as profile:
                stderr_log = Path(profile) / "chromium_stderr.log"
                flags = [
                    chrome,
                    "--headless=new",
                    "--disable-gpu-sandbox",
                    "--use-gl=angle",
                    "--use-angle=swiftshader",
                    "--enable-webgl",
                    "--ignore-gpu-blocklist",
                    "--no-first-run",
                    "--disable-extensions",
                    "--disable-dev-shm-usage",
                    "--mute-audio",
                    f"--remote-debugging-port={cdp_port}",
                    f"--user-data-dir={profile}",
                    "about:blank",
                ]
                if os.environ.get("GITHUB_ACTIONS") == "true" or (
                    hasattr(os, "geteuid") and os.geteuid() == 0
                ):
                    flags.insert(1, "--no-sandbox")
                with stderr_log.open("wb") as err_fh:
                    proc = subprocess.Popen(
                        flags,
                        stdout=subprocess.DEVNULL,
                        stderr=err_fh,
                        start_new_session=True,
                    )
                cdp = None
                try:
                    deadline = time.monotonic() + readiness_s
                    while time.monotonic() < deadline:
                        if proc.poll() is not None:
                            break
                        try:
                            with urllib.request.urlopen(
                                f"http://127.0.0.1:{cdp_port}/json/list", timeout=2
                            ) as r:
                                targets = json.loads(r.read().decode("utf-8"))
                            page = next(
                                (
                                    t
                                    for t in targets
                                    if t.get("type") == "page" and t.get("webSocketDebuggerUrl")
                                ),
                                None,
                            )
                            if page:
                                ws_url = page["webSocketDebuggerUrl"]
                                break
                        except (OSError, HTTPException, ValueError):
                            time.sleep(0.25)
                    if not ws_url:
                        tail = _tail_file(stderr_log)
                        rc = proc.poll()
                        detail = f"rc={rc}" if rc is not None else f"timeout={readiness_s:.1f}s"
                        raise RuntimeError(
                            f"Chromium DevTools endpoint did not become ready ({detail})"
                            + (f"\nChromium stderr:\n{tail}" if tail else "")
                        )

                    cdp = _MinimalCDP(ws_url)
                    cdp.send_cmd("Runtime.enable")
                    cdp.send_cmd("Log.enable")
                    cdp.send_cmd("Page.enable")
                    cdp.send_cmd("Page.navigate", {"url": url})

                    eval_id = -1
                    last_poll = 0.0
                    smoke_deadline = time.monotonic() + timeout_s
                    while time.monotonic() < smoke_deadline:
                        now = time.monotonic()
                        if now - last_poll >= 1.5:
                            last_poll = now
                            eval_id = cdp.send_cmd(
                                "Runtime.evaluate",
                                {
                                    "expression": (
                                        "(() => { const c = document.querySelector('canvas');"
                                        " return {w: c ? c.width : 0, h: c ? c.height : 0,"
                                        " status: (document.getElementById('status')?.style.display || '')}; })()"
                                    ),
                                    "returnByValue": True,
                                },
                            )
                        msg = cdp.recv_json()
                        if not msg:
                            continue
                        method = msg.get("method", "")
                        if method == "Runtime.consoleAPICalled":
                            args = msg.get("params", {}).get("args", [])
                            line = " ".join(str(a.get("value", a.get("description", ""))) for a in args)
                            console_lines.append(line)
                            if "Godot Engine" in line or "single-threaded" in line:
                                engine_started = True
                        elif method == "Runtime.exceptionThrown":
                            details = msg.get("params", {}).get("exceptionDetails", {})
                            exceptions.append(
                                details.get("text", "")
                                + " "
                                + str(details.get("exception", {}).get("description", ""))
                            )
                        elif method == "Log.entryAdded":
                            entry = msg.get("params", {}).get("entry", {})
                            txt = str(entry.get("text", ""))
                            lvl = str(entry.get("level", ""))
                            if lvl == "error" or any(m in txt for m in ERROR_MARKERS):
                                bad_logs.append(f"{lvl}: {txt}")
                        elif msg.get("id") == eval_id:
                            val = msg.get("result", {}).get("result", {}).get("value", {})
                            if (
                                isinstance(val, dict)
                                and int(val.get("w", 0)) >= 300
                                and int(val.get("h", 0)) >= 200
                            ):
                                canvas_ok = True
                                if engine_started:
                                    break
                    if canvas_ok and engine_started:
                        grace_end = time.monotonic() + 4.0
                        while time.monotonic() < grace_end:
                            msg = cdp.recv_json()
                            if not msg:
                                continue
                            method = msg.get("method", "")
                            if method == "Runtime.consoleAPICalled":
                                args = msg.get("params", {}).get("args", [])
                                console_lines.append(
                                    " ".join(str(a.get("value", a.get("description", ""))) for a in args)
                                )
                            elif method == "Runtime.exceptionThrown":
                                details = msg.get("params", {}).get("exceptionDetails", {})
                                exceptions.append(details.get("text", ""))
                            elif method == "Log.entryAdded":
                                entry = msg.get("params", {}).get("entry", {})
                                txt = str(entry.get("text", ""))
                                if entry.get("level") == "error" or any(m in txt for m in ERROR_MARKERS):
                                    bad_logs.append(txt)
                finally:
                    if cdp:
                        cdp.close()
                    _stop_browser(proc)

            marker_hits = [ln for ln in console_lines if any(m in ln for m in ERROR_MARKERS)]
            return {
                "url": url,
                "attempt": attempt + 1,
                "passed": canvas_ok and engine_started and not exceptions and not bad_logs and not marker_hits,
                "canvas_ok": canvas_ok,
                "engine_started": engine_started,
                "exceptions": exceptions,
                "bad_logs": bad_logs,
                "console_marker_hits": marker_hits,
                "console_lines_sample": console_lines[:25],
            }
        except RuntimeError as exc:
            last_error = exc
            if not ws_url and attempt < retries:
                time.sleep(0.5)
                continue
            raise
    assert last_error is not None
    raise last_error


def smoke_test_in_chromium(unpacked: Path, timeout_s: float = 45.0) -> dict:
    chrome = _find_chromium()
    if not chrome:
        raise RuntimeError("No Chromium/Chrome binary found on PATH")

    _QuietHandler.status_log = []
    handler = functools.partial(_QuietHandler, directory=str(unpacked))
    httpd = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    http_port = int(httpd.server_address[1])
    server_thread = threading.Thread(target=httpd.serve_forever, daemon=True)
    server_thread.start()

    try:
        # Confirm lookout.html is served directly with HTTP 200.
        with urllib.request.urlopen(f"http://127.0.0.1:{http_port}/lookout.html", timeout=10) as resp:
            if resp.status != 200:
                raise RuntimeError(f"lookout.html returned HTTP {resp.status}")

        base_url = f"http://127.0.0.1:{http_port}/index.html"
        trial_url = f"http://127.0.0.1:{http_port}/index.html?trial=open_belt"
        main_smoke = _smoke_url_in_chromium(chrome, base_url, timeout_s=timeout_s)
        trial_smoke = _smoke_url_in_chromium(chrome, trial_url, timeout_s=timeout_s)
    finally:
        httpd.shutdown()
        httpd.server_close()

    http_errors = [(p, c) for p, c in _QuietHandler.status_log if c >= 400 and p != "/favicon.ico"]
    trial_ok = bool(trial_smoke.get("passed", False))
    passed = bool(main_smoke.get("passed", False)) and trial_ok and not http_errors
    return {
        "passed": passed,
        "canvas_ok": bool(main_smoke.get("canvas_ok", False)),
        "engine_started": bool(main_smoke.get("engine_started", False)),
        "trial_deep_link_ok": trial_ok,
        "http_errors": http_errors,
        "exceptions": main_smoke.get("exceptions", []),
        "bad_logs": main_smoke.get("bad_logs", []),
        "console_marker_hits": main_smoke.get("console_marker_hits", []),
        "console_lines_sample": main_smoke.get("console_lines_sample", []),
        "trial_smoke": {
            "passed": trial_ok,
            "canvas_ok": bool(trial_smoke.get("canvas_ok", False)),
            "engine_started": bool(trial_smoke.get("engine_started", False)),
            "exceptions": trial_smoke.get("exceptions", []),
            "bad_logs": trial_smoke.get("bad_logs", []),
            "console_marker_hits": trial_smoke.get("console_marker_hits", []),
        },
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out-dir", type=Path, required=True)
    parser.add_argument(
        "--godot-bin",
        type=Path,
        default=Path.home() / ".local/godot-4.8" / f"Godot_v{GODOT_VERSION}_linux.x86_64",
    )
    parser.add_argument(
        "--templates-dir",
        type=Path,
        default=Path.home() / ".local/share/godot/export_templates" / TEMPLATE_DIR_VERSION,
    )
    parser.add_argument("--skip-browser-check", action="store_true")
    args = parser.parse_args(argv)

    out = args.out_dir.resolve()
    out.mkdir(parents=True, exist_ok=True)
    if any(out.iterdir()):
        parser.error("Choose an empty output directory so stale files cannot pass verification.")

    with tempfile.TemporaryDirectory(prefix="waa-web-") as td:
        work = Path(td).resolve()
        ensure_godot_and_web_template(args.godot_bin, args.templates_dir, work)

        xdg = work / "xdg_data"
        (xdg / "godot/export_templates").mkdir(parents=True)
        (xdg / "godot/export_templates" / TEMPLATE_DIR_VERSION).symlink_to(args.templates_dir.resolve())
        env = dict(os.environ, XDG_DATA_HOME=str(xdg), HOME=str(work / "home"))
        (work / "home").mkdir()

        game = work / "game"
        shutil.copytree(ROOT / "game", game, ignore=shutil.ignore_patterns(".godot", "builds"))
        stage = work / "web"
        stage.mkdir()

        def run_godot(label: str, cmd: list[str]) -> str:
            log_path = out / f"{label}.log"
            with log_path.open("wb") as fh:
                res = subprocess.run(cmd, env=env, stdout=fh, stderr=subprocess.STDOUT, timeout=240, check=False)
            text = log_path.read_text(encoding="utf-8", errors="replace")
            if res.returncode != 0 or any(m in text for m in ERROR_MARKERS):
                print(text)
                raise RuntimeError(f"Web {label} failed (rc={res.returncode})")
            return text

        run_godot(
            "import",
            [str(args.godot_bin), "--headless", "--audio-driver", "Dummy", "--path", str(game), "--import"],
        )
        run_godot(
            "export",
            [
                str(args.godot_bin),
                "--headless",
                "--audio-driver",
                "Dummy",
                "--path",
                str(game),
                "--export-release",
                "Web",
                str(stage / "index.html"),
            ],
        )

        # Ensure lookout.html sits next to index.html for relative ./lookout.html launch.
        if not (stage / "lookout.html").is_file():
            shutil.copyfile(game / "lookout.html", stage / "lookout.html")

        for required in ("index.html", "index.wasm", "index.pck", "index.js", "lookout.html"):
            req_path = stage / required
            if not req_path.is_file() or req_path.stat().st_size == 0:
                raise RuntimeError(f"Missing or empty exported Web asset: {required}")

        index_html = stage / "index.html"
        index_html.write_text(inject_trial_bridge(index_html.read_text(encoding="utf-8")), encoding="utf-8")
        check_bundle_clean(stage)

        archive = out / "when-apes-attack-web.zip"
        epoch = desktop.source_date_epoch()
        members = desktop.write_deterministic_zip(stage, archive, epoch=epoch, include_root_dir=False)
        archive_sha256 = desktop.digest(archive)
        (out / "SHA256SUMS").write_bytes(f"{archive_sha256}  {archive.name}\n".encode("ascii"))

        browser_result = {"skipped": True, "passed": True}
        if not args.skip_browser_check:
            unpacked = work / "unpacked"
            desktop._safe_extract_zip(archive, unpacked)
            browser_result = smoke_test_in_chromium(unpacked)
            if not browser_result["passed"]:
                (out / "web_rehearsal_receipt.json").write_text(
                    json.dumps({"passed": False, "browser_smoke": browser_result}, indent=2) + "\n",
                    encoding="utf-8",
                )
                raise RuntimeError(f"Headless Chromium smoke check failed: {browser_result}")

        receipt = {
            "issue": 30,
            "suite": "single_threaded_web_rehearsal",
            "passed": True,
            "timestamp_utc": datetime.now(UTC).strftime("%Y-%m-%dT%H:%M:%SZ"),
            "candidate": {
                "archive_filename": archive.name,
                "archive_bytes": archive.stat().st_size,
                "archive_sha256": archive_sha256,
                "source_date_epoch": epoch,
                "engine_version": GODOT_VERSION,
                "export_preset": "Web",
                "single_threaded": True,
                "members": members,
            },
            "browser_smoke": browser_result,
            "evidence_classes": {
                "web_browser_smoke": "skipped" if args.skip_browser_check else "passed",
                "real_browser_audio_fps": "not_run",
                "real_controller": "not_run",
                "human_fun_verdict": "not_run",
                "publish_status": "not_published (artifact only; Pages deploy requires separate owner approval)",
            },
        }
        (out / "web_rehearsal_receipt.json").write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
        print(f"Passed single-threaded Web rehearsal: {archive.name} ({archive.stat().st_size} bytes, sha256={archive_sha256})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
