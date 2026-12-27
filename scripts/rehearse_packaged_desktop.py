"""Build and exercise a native Windows or macOS candidate without publishing it."""

import argparse
import hashlib
import json
import os
import platform
import plistlib
import shutil
import stat
import subprocess
import sys
import tempfile
import zipfile
from datetime import UTC, datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
VERSION = "4.8-stable"
TARGETS = {"win32": "windows-x86_64", "darwin": "macos-universal"}
ENGINE = {"win32": "win64.exe.zip", "darwin": f"macos.{platform.machine()}.zip"}
# https://github.com/godotengine/godot/releases/download/4.8-stable/SHA512-SUMS.txt
DIGESTS = {
    "win64.exe.zip": (
        "77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c"
        "06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a"
    ),
    "macos.arm64.zip": (
        "3df1db4f3b3ecfaf9d759166e3129881a3cf88e3c2ad9190cbd6d7831c42826a"
        "a13aa468e71d83c27368c6fabd0f5689b6902ce3ce350e60a04ac081ae8991b5"
    ),
    "macos.x86_64.zip": (
        "17bfb243272f764d2b29e3748f102ea9a4115b8f2dd40d88b951415b996d158b"
        "70dd79f9df3236bab06084ae06123e5374b098a4f84e6b070904f17c9e9eb5f8"
    ),
    "export_templates.tpz": (
        "1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed49"
        "7fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307"
    ),
}
MAC = sys.platform == "darwin"
APP = "When Apes Attack.app"
HEADLESS = ["--headless", "--audio-driver", "Dummy", "--fixed-fps", "60"]


def digest(path, algorithm="sha256"):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, algorithm).hexdigest()


def source_date_epoch() -> int:
    env = os.environ.get("SOURCE_DATE_EPOCH", "").strip()
    if env.isdigit():
        return int(env)
    try:
        out = subprocess.check_output(
            ["git", "-C", str(ROOT), "log", "-1", "--format=%ct"],
            text=True,
            stderr=subprocess.DEVNULL,
        ).strip()
    except (OSError, subprocess.CalledProcessError):
        out = ""
    return int(out) if out.isdigit() else 1700000000


def _zip_date_time(epoch: int) -> tuple[int, int, int, int, int, int]:
    dt = datetime.fromtimestamp(max(epoch, 315532800), tz=UTC)
    return (dt.year, dt.month, dt.day, dt.hour, dt.minute, dt.second)


def write_deterministic_zip(
    stage: Path,
    archive_path: Path,
    *,
    epoch: int | None = None,
    executable_paths: set[Path] | None = None,
    exclude_exe_except: Path | None = None,
    include_root_dir: bool = True,
) -> list[str]:
    stamp = source_date_epoch() if epoch is None else epoch
    dt = _zip_date_time(stamp)
    base = stage.parent if include_root_dir else stage
    exec_set = {p.resolve() for p in (executable_paths or set())}
    allowed_exe = exclude_exe_except.resolve() if exclude_exe_except else None
    members: list[str] = []
    with zipfile.ZipFile(archive_path, "w", zipfile.ZIP_DEFLATED) as z:
        for file in sorted(stage.rglob("*"), key=lambda p: p.relative_to(base).as_posix()):
            name = file.relative_to(base).as_posix()
            if (
                file.is_symlink()
                or "archive-2000" in name.lower()
                or (
                    not file.is_dir()
                    and file.suffix.lower() in {".exe", ".cpp"}
                    and (allowed_exe is None or file.resolve() != allowed_exe)
                )
            ):
                raise RuntimeError(f"Unexpected package member {name}")
            if file.is_dir():
                info = zipfile.ZipInfo(name + "/", date_time=dt)
                info.compress_type = zipfile.ZIP_STORED
                info.create_system = 3
                info.external_attr = (0o40755 << 16) | 0x10
                z.writestr(info, b"")
                members.append(info.filename)
            else:
                is_exec = file.resolve() in exec_set or (
                    os.name != "nt" and bool(file.stat().st_mode & 0o111)
                )
                mode = 0o100755 if is_exec else 0o100644
                info = zipfile.ZipInfo(name, date_time=dt)
                info.compress_type = zipfile.ZIP_DEFLATED
                info.create_system = 3
                info.external_attr = mode << 16
                z.writestr(info, file.read_bytes())
                members.append(info.filename)
    return members


def download(cache, suffix):
    path = cache / f"Godot_v{VERSION}_{suffix}"
    if not path.exists():
        url = f"https://github.com/godotengine/godot/releases/download/{VERSION}/{path.name}"
        with tempfile.TemporaryDirectory(dir=cache) as temp:
            part = Path(temp) / path.name
            subprocess.run(
                [
                    "curl",
                    "--proto",
                    "=https",
                    "--proto-redir",
                    "=https",
                    "-fsSL",
                    "--retry",
                    "3",
                    "-o",
                    part,
                    url,
                ],
                check=True,
            )
            if digest(part, "sha512") != DIGESTS[suffix]:
                raise RuntimeError(f"SHA-512 mismatch for {path.name}")
            part.replace(path)
    if digest(path, "sha512") != DIGESTS[suffix]:
        raise RuntimeError(f"SHA-512 mismatch. Remove {path} before retrying.")
    return path


def _safe_extract_zip(archive, dest):
    root = Path(dest).resolve()
    with zipfile.ZipFile(archive) as z:
        for info in z.infolist():
            name = info.filename
            if name.startswith(("/", "\\")) or ".." in Path(name).parts:
                raise RuntimeError(f"Unsafe archive path {name}")
            if os.name == "nt" and ":" in name:
                raise RuntimeError(f"Unsafe archive drive path {name}")
            mode = info.external_attr >> 16
            if stat.S_ISLNK(mode):
                raise RuntimeError(f"Symlink archive member {name}")
            target = (root / name).resolve()
            if target != root and root not in target.parents:
                raise RuntimeError(f"Archive member escapes target: {name}")
        z.extractall(root)


def unpack(archive, dest):
    if MAC:
        # Preserve app and launcher executable bits.
        subprocess.run(["ditto", "-x", "-k", archive, dest], check=True)
    else:
        _safe_extract_zip(archive, dest)


def install(work, cache, home):
    unpack(download(cache, ENGINE[sys.platform]), work)
    data = home / "Library/Application Support" if MAC else home
    templates = data / "Godot/export_templates" / VERSION.replace("-", ".")
    templates.mkdir(parents=True)
    files = (
        ["macos.zip"]
        if MAC
        else [
            "windows_debug_x86_64.exe",
            "windows_release_x86_64.exe",
        ]
    )
    with zipfile.ZipFile(download(cache, "export_templates.tpz")) as z:
        for name in [*files, "version.txt"]:
            with (
                z.open("templates/" + name) as src,
                (templates / name).open("wb") as dst,
            ):
                shutil.copyfileobj(src, dst)
    return work / (
        "Godot.app/Contents/MacOS/Godot" if MAC else f"Godot_v{VERSION}_win64.exe"
    )


def run(command, cwd, home, log, marker="", expected=0):
    print(f"Running {log.stem}", flush=True)
    env = dict(os.environ, HOME=str(home), APPDATA=str(home), LOCALAPPDATA=str(home))
    with log.open("wb") as stream:
        result = subprocess.run(
            command,
            cwd=cwd,
            env=env,
            stdout=stream,
            stderr=subprocess.STDOUT,
            timeout=180,
            check=False,  # The missing-pack check expects a specific nonzero exit.
        )
    output = log.read_text(encoding="utf-8", errors="replace")
    errors = (
        "ERROR:",
        "Parse Error:",
        "Failed to load script",
        "ObjectDB instances were leaked",
    )
    if (
        result.returncode != expected
        or marker not in output
        or any(s in output for s in errors)
    ):
        print(output)
        raise RuntimeError(
            f"Failed {log.name} with exit {result.returncode}, expected {expected} and {marker!r}"
        )
    return output


def game_files(bundle):
    if not MAC:
        return bundle / "when-apes-attack.exe", bundle / "when-apes-attack.pck"
    contents = bundle / APP / "Contents"
    name = plistlib.loads((contents / "Info.plist").read_bytes())["CFBundleExecutable"]
    return contents / "MacOS" / name, contents / "Resources" / f"{name}.pck"


def package(stage, out, work):
    launcher = "play-macos.command" if MAC else "play-windows.bat"
    source = "packaged-macos-launcher.sh" if MAC else "packaged-windows-launcher.bat"
    shutil.copyfile(ROOT / "scripts" / source, stage / launcher)
    (stage / launcher).chmod(0o755)
    exe, pack = game_files(stage)
    if not (exe.stat().st_size and pack.stat().st_size):
        raise RuntimeError("Empty executable or data pack")
    archive = out / f"{stage.name}.zip"
    epoch = source_date_epoch()
    members = write_deterministic_zip(
        stage,
        archive,
        epoch=epoch,
        executable_paths={exe, stage / launcher},
        exclude_exe_except=exe,
        include_root_dir=True,
    )
    checksum = digest(archive)
    (out / "SHA256SUMS").write_bytes(f"{checksum}  {archive.name}\n".encode())
    unpack(archive, work / "unpacked")
    bundle = work / "unpacked" / stage.name
    binary, pck = game_files(bundle)
    if digest(binary) != digest(exe) or digest(pck) != digest(pack):
        raise RuntimeError("Unpacked binary or data pack differs from export")
    if MAC:
        subprocess.run(["lipo", binary, "-verify_arch", "arm64", "x86_64"], check=True)
    candidate = {
        "archive_filename": archive.name,
        "archive_bytes": archive.stat().st_size,
        "archive_sha256": checksum,
        "source_date_epoch": epoch,
        "executable_sha256": digest(binary),
        "external_pck_sha256": digest(pck),
        "members": members,
    }
    return bundle / launcher, pck, candidate


def verify(launcher, pack, home, out):
    def launch(name, marker, *args, expected=0):
        save = "campaign" if name in ("chapter", "reopen") else name
        command = [
            launcher,
            *HEADLESS,
            "--",
            *args,
            f"--save-path={home.as_posix()}/{save}.cfg",
        ]
        return run(
            command, launcher.parent, home, out / f"{name}.log", marker, expected
        )

    # A missing pack in a direct GUI launch triggers a modal OS alert even headless.
    backup = pack.rename(home / "missing.pck")
    try:
        output = launch("missing_pck", pack.name, "--smoke-test", expected=2)
        if "re-extract" not in output.lower():
            raise RuntimeError("Missing data diagnostic did not explain recovery")
    finally:
        backup.rename(pack)

    launch("smoke", "[SMOKE] ALL SYSTEMS GREEN!", "--smoke-test")
    chapter = out / "chapter"
    chapter.mkdir()
    launch(
        "chapter",
        "[CHAPTER-VERIFY] ALL CHECKS PASSED",
        "--verify-chapter",
        "--seed=20000728",
        f"--receipt-dir={chapter.as_posix()}",
    )
    for path in (
        home / "campaign.cfg",
        chapter / "chapter_receipt.md",
        chapter / "chapter_replay.json",
    ):
        if not path.stat().st_size:
            raise RuntimeError(f"Empty {path}")
    launch(
        "reopen",
        "[REOPEN-VERIFY] ALL CHECKS PASSED",
        "--verify-reopen",
        f"--reopen-out={out.as_posix()}/reopen_receipt.json",
    )
    launch(
        "coop",
        "[COOP-VERIFY] ALL CHECKS PASSED",
        "--verify-coop",
        f"--receipt-out={out.as_posix()}/coop_receipt.json",
    )
    arcade = ("delivery", "cup", "reentry")
    for mode in arcade:
        launch(
            mode,
            f"[{mode.upper()}-VERIFY] ALL CHECKS PASSED",
            f"--verify-{mode}",
            f"--receipt-out={out.as_posix()}/{mode}_receipt.json",
        )
    counts = {}
    for name in ("chapter", "reopen", "coop", *arcade):
        path = (chapter if name == "chapter" else out) / f"{name}_receipt.json"
        result = json.loads(path.read_text(encoding="utf-8"))
        if (
            result["passed"] is not True
            or not 0 < result["checks_passed"] == result["checks_total"]
        ):
            raise RuntimeError(f"Invalid verification receipt {path}")
        counts[name] = result["checks_passed"]
    return counts


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out-dir", type=Path, required=True)
    parser.add_argument("--cache-dir", type=Path)
    args = parser.parse_args()
    if sys.platform not in TARGETS:
        parser.error(
            "Run on Windows or macOS. For Linux use rehearse_packaged_linux.sh."
        )
    out = args.out_dir.resolve()
    out.mkdir(parents=True, exist_ok=True)
    if any(out.iterdir()):
        parser.error(
            "Choose an empty output directory so stale files cannot pass verification."
        )

    with tempfile.TemporaryDirectory(prefix="waa-desktop-") as temp:
        work = Path(temp).resolve()
        cache = args.cache_dir.resolve() if args.cache_dir else work
        cache.mkdir(parents=True, exist_ok=True)
        editor = work / "editor"
        home = work / "player"
        home.mkdir()
        engine = install(work, cache, editor)
        game = work / "game"
        shutil.copytree(
            ROOT / "game", game, ignore=shutil.ignore_patterns(".godot", "builds")
        )
        stage = work / f"when-apes-attack-{TARGETS[sys.platform]}"
        stage.mkdir()
        preset = "macOS" if MAC else "Windows Desktop"
        target = stage / (APP if MAC else "when-apes-attack.exe")
        command = [engine, *HEADLESS, "--path", game]
        run([*command, "--import"], work, editor, out / "import.log")
        run(
            [*command, "--export-release", preset, target],
            work,
            editor,
            out / "export.log",
        )
        launcher, pack, candidate = package(stage, out, work)
        counts = verify(launcher, pack, home, out)
        receipt = {
            "issue": 8,
            "passed": True,
            "candidate": dict(
                candidate,
                engine_version=VERSION,
                export_preset=preset,
                target=TARGETS[sys.platform],
            ),
            "missing_pck_launch_failure": {"passed": True, "exit_code": 2},
            "checks_passed": counts,
            "evidence_classes": {
                "packaged_synthetic_input": "passed",
                "real_controller": "not_run",
                "human_fun_verdict": "not_run",
                "historical_provenance_gate": "separate_gate",
                "publish_status": "not_published",
            },
        }
        (out / "rehearsal_receipt.json").write_text(
            json.dumps(receipt, indent=2) + "\n", encoding="utf-8"
        )
        print(f"Passed {preset} packaged rehearsal {counts}")


if __name__ == "__main__":
    main()
