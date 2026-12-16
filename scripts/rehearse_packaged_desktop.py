"""Build and exercise a native Windows or macOS candidate without publishing it."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
VERSION = "4.7.2-stable"
TARGETS = {"win32": "windows-x86_64", "darwin": "macos-universal"}
ENGINE = {"win32": "win64.exe.zip", "darwin": "macos.universal.zip"}
# https://github.com/godotengine/godot/releases/download/4.7.2-stable/SHA512-SUMS.txt
DIGESTS = {
    "win64.exe.zip": (
        "83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb7"
        "09bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993"
    ),
    "macos.universal.zip": (
        "38aa16e5bba2083941fc5b3e54be0089bd4cc35e32415f5b9fd9a8a6a7b98182"
        "55d44532ea8ef94b5aef56c4b407c2d634fa4f657e4ebe681ebbf59b7bac69ca"
    ),
    "export_templates.tpz": (
        "ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5"
        "f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079"
    ),
}
MAC = sys.platform == "darwin"
APP = "When Apes Attack.app"
HEADLESS = ["--headless", "--audio-driver", "Dummy", "--fixed-fps", "60"]


def digest(path, algorithm="sha256"):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, algorithm).hexdigest()


def download(cache, suffix):
    path = cache / f"Godot_v{VERSION}_{suffix}"
    if not path.exists():
        url = f"https://github.com/godotengine/godot/releases/download/{VERSION}/{path.name}"
        with tempfile.TemporaryDirectory(dir=cache) as temp:
            part = Path(temp) / path.name
            subprocess.run(
                ["curl", "--proto", "=https", "-fsSL", "--retry", "3", "-o", part, url],
                check=True,
            )
            if digest(part, "sha512") != DIGESTS[suffix]:
                raise RuntimeError(f"SHA-512 mismatch for {path.name}")
            part.replace(path)
    if digest(path, "sha512") != DIGESTS[suffix]:
        raise RuntimeError(f"SHA-512 mismatch. Remove {path} before retrying.")
    return path


def unpack(archive, dest):
    if MAC:
        # Preserve app and launcher executable bits.
        subprocess.run(["ditto", "-x", "-k", archive, dest], check=True)
    else:
        with zipfile.ZipFile(archive) as z:
            z.extractall(dest)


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
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as z:
        for file in sorted(stage.rglob("*")):
            name = file.relative_to(stage.parent).as_posix()
            if (
                file.is_symlink()
                or "archive-2000" in name.lower()
                or (file != exe and file.suffix.lower() in {".exe", ".cpp"})
            ):
                raise RuntimeError(f"Unexpected package member {name}")
            z.write(file, name)
        members = z.namelist()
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
