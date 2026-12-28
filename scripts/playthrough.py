"""Run the headless gameplay checks in a disposable Godot project and profile."""

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SEED = 20000728
SUITES = {
    "chapter": "chapter_receipt_verifier",
    "reopen": "reopen_verifier",
    "coop": "coop_ownership_verifier",
    "delivery": "special_delivery_verifier",
    "cup": "tree_cup_verifier",
    "reentry": "reentry_verifier",
}
SCRIPTS = {
    "original": "ORIGINAL-VERIFY",
    "silverback": "SILVERBACK",
    "bosses": "BOSSES",
    "menu": "MENU",
    "access": "ACCESS",
    "post": "POST",
    "bay": "BAY-VERIFY",
    "steal": "STEAL",
    "kinematics": "KINEMATICS",
    "combat": "COMBAT",
    "tenx": "TENX",
    "tools": "TOOLS",
    "pads": "PADS",
    "feedback": "FEEDBACK",
    "flow": "FLOW",
    "wheelie": "WHEELIE",
    "horde": "HORDE",
    "polish": "POLISH",
    "ghost": "GHOST",
    "chase": "CHASE",
    "depot_save": "DEPOT",
    "depot_resume": "DEPOT",
    "campaign_solo": "CAMPAIGN",
    "campaign_pair": "CAMPAIGN",
}
ERRORS = (
    "ERROR:",
    "Parse Error:",
    "Failed to load script",
    "ObjectDB instances were leaked",
)


def command(name, godot, work, out):
    args = [
        godot,
        "--headless",
        "--audio-driver",
        "Dummy",
        "--path",
        str(work / "game"),
    ]
    if name == "import":
        return [*args, "--import"]
    args.extend(["--fixed-fps", "60"])
    if name in SCRIPTS:
        script = name.split("_")[0]
        args.extend(["--script", f"../scripts/verify_{script}.gd"])
    save = "campaign" if name in ("chapter", "reopen") else name
    if name.startswith("depot_"):
        save = "depot"
    if name == "ghost":
        save = "reentry"
    args.extend(["--", f"--seed={SEED}", f"--save-path={work.as_posix()}/{save}.cfg"])
    if name == "depot_resume":
        args.append("--resume-depot")
    if name == "campaign_pair":
        args.append("--pair")
    if name == "smoke":
        args.append("--smoke-test")
    elif name in SUITES:
        args.append(f"--verify-{name}")
        if name == "chapter":
            args.append(f"--receipt-dir={out.as_posix()}/chapter")
        else:
            flag = "reopen-out" if name == "reopen" else "receipt-out"
            args.append(f"--{flag}={out.as_posix()}/{name}_receipt.json")
    return args


def receipt_summary(name, work, out):
    folder = out / "chapter" if name == "chapter" else out
    path = folder / f"{name}_receipt.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    total = data["checks_total"]
    if (
        data["suite"] != SUITES[name]
        or data["passed"] is not True
        or type(total) is not int
        or type(data["checks_passed"]) is not int
        or total <= 0
        or total != data["checks_passed"]
        or total != len(data["checks"])
        or any(check["passed"] is not True for check in data["checks"])
    ):
        raise ValueError(f"Inconsistent or failed checks in {path.name}")
    summary = {"checks": total, "receipt": path.relative_to(out).as_posix()}
    if name == "chapter":
        replay = json.loads(
            (folder / "chapter_replay.json").read_text(encoding="utf-8")
        )
        if (
            not (work / "campaign.cfg").stat().st_size
            or not replay["input_transitions"]
        ):
            raise ValueError("Empty checkpoint or chapter replay")
        summary.update(
            progression=data["chapter_progression"],
            locked_gate_blocks=data["negative_twin"]["locked_gate_blocks"],
            museum_save_unchanged=data["museum_isolation"]["checkpoint_file_identical"],
            input_transitions=len(replay["input_transitions"]),
            physics_frames=replay["total_physics_frames"],
        )
    elif name == "reopen":
        summary["resumed"] = data["continue_campaign"]
    elif name == "coop":
        summary["synthetic_devices"] = data["devices"]
    else:
        summary["actions"] = [check["name"] for check in data["checks"]]
    return summary


def verify_campaign(actions, riders):
    """Demand one completed journey in order, including each seat on the road."""
    expected = []
    for act in range(1, 7):
        expected.extend(
            [
                f"Act {act} checkpoint, {riders} rider(s)",
                f"Act {act} objective and boss",
            ]
        )
        if act == 2:
            expected.extend(f"Road finish P{i + 1}" for i in range(riders))
    expected.extend(["All acts recorded", "Victory returns to title"])
    observed = [
        line.split(", ", 1)[0] if "objective and boss," in line else line
        for line in actions
    ]
    if observed != expected:
        raise ValueError(f"Incomplete or out-of-order {riders}-rider campaign")


def verify_retries(log):
    """Reject short runs, duplicate attempts, timing drift and false banks."""
    rows = [line.split() for line in log.splitlines() if line.startswith("[RETRY]")]
    if len(rows) != 100:
        raise ValueError("Expected 100 wheelie retries")
    traces = {}
    for i, row in enumerate(rows):
        button = ("key", "pad")[i % 2]
        tick = (176, 146, 191)[i % 3]
        if len(row) != 6 or row[1:4] != [str(i + 1), button, str(tick)]:
            raise ValueError("Unexpected wheelie input")
        finish = int(row[4])
        previous = traces.setdefault((button, tick), finish)
        if (
            not tick < finish <= 300
            or previous != finish
            or row[5] != str(int(tick == 176))
        ):
            raise ValueError("Wheelie timing or socket mismatch")
    return len(rows)


def summarize(name, log, work, out):
    for line in log.splitlines():
        if any(error in line for error in ERRORS):
            raise ValueError(line)
    if name == "import":
        engine = re.search(r"Godot Engine v(\S+)", log)
        if not engine:
            raise ValueError("Missing Godot engine banner")
        return {"engine": engine.group(1)}
    tag = SCRIPTS.get(name, f"{name.upper()}-VERIFY")
    marker = (
        "[SMOKE] ALL SYSTEMS GREEN!"
        if name == "smoke"
        else f"[{tag}] ALL CHECKS PASSED"
    )
    if not any(
        line == marker or (name in SUITES and line.startswith(marker + " "))
        for line in log.splitlines()
    ):
        raise ValueError(f"Missing {marker}")
    if name == "smoke":
        stages = re.findall(r"\[SMOKE\] Stage (\d+) OK: (.+)", log)
        if [index for index, _ in stages] != list("123456"):
            raise ValueError("Expected six stage boots")
        return {"stages_booted": [title for _, title in stages]}
    if name in SCRIPTS:
        prefix = f"[{tag}] PASS "
        actions = [
            line[len(prefix) :] for line in log.splitlines() if line.startswith(prefix)
        ]
        if not actions or f"[{tag}] FAIL " in log:
            raise ValueError(f"Missing or failed {name} checks")
        if tag == "CAMPAIGN":
            verify_campaign(actions, 2 if name == "campaign_pair" else 1)
        if tag == "WHEELIE":
            return {
                "checks": len(actions),
                "actions": actions,
                "retries": verify_retries(log),
            }
        return {"checks": len(actions), "actions": actions}
    return receipt_summary(name, work, out)


def play(godot, work, out):
    shutil.copytree(
        ROOT / "game", work / "game", ignore=shutil.ignore_patterns(".godot", "builds")
    )
    (work / "scripts").mkdir()
    for name in sorted({run.split("_")[0] for run in SCRIPTS}):
        shutil.copyfile(
            ROOT / f"scripts/verify_{name}.gd", work / f"scripts/verify_{name}.gd"
        )
    profile = work / "profile"
    profile.mkdir()
    env = os.environ.copy()
    for key in (
        "HOME",
        "USERPROFILE",
        "APPDATA",
        "LOCALAPPDATA",
        "XDG_CONFIG_HOME",
        "XDG_DATA_HOME",
        "XDG_CACHE_HOME",
        "XDG_STATE_HOME",
    ):
        env[key] = str(profile)
    (out / "chapter").mkdir()
    results = {}
    for name in ("import", "smoke", *SUITES, *SCRIPTS):
        if name == "reopen" and not results["chapter"]["passed"]:
            results[name] = {"passed": False, "skipped": "Chapter failed"}
            continue
        if name in ("delivery", "depot_save") and (work / "campaign.cfg").is_file():
            # Packaged checks cover an empty profile. Also run with a real checkpoint.
            target = "delivery" if name == "delivery" else "depot"
            shutil.copyfile(work / "campaign.cfg", work / f"{target}.cfg")
        log = out / f"{name}.log"
        result = results[name] = {"passed": False, "log": log.name}
        start = time.monotonic()
        try:
            with log.open("wb") as stream:
                subprocess.run(
                    command(name, godot, work, out),
                    cwd=work,
                    env=env,
                    stdout=stream,
                    stderr=subprocess.STDOUT,
                    check=True,
                    timeout=180,
                )
            result.update(
                summarize(
                    name, log.read_text(encoding="utf-8", errors="replace"), work, out
                )
            )
            result["passed"] = True
        except (
            OSError,
            subprocess.SubprocessError,
            ValueError,
            KeyError,
            TypeError,
        ) as exc:
            result["error"] = str(exc)
        result["machine_seconds"] = round(time.monotonic() - start, 3)
        print(
            name,
            "PASS" if result["passed"] else "FAIL",
            result.get("error", ""),
            flush=True,
        )
        if name == "import" and not result["passed"]:
            break
    return results


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--godot", required=True, help="Godot 4.8 executable or command on PATH"
    )
    parser.add_argument(
        "--out", type=Path, help="Empty output directory (default builds/playthrough-*)"
    )
    args = parser.parse_args(argv)
    if args.out:
        out = args.out.resolve()
        out.mkdir(parents=True, exist_ok=True)
        if any(out.iterdir()):
            parser.error("--out must be empty")
    else:
        (ROOT / "builds").mkdir(exist_ok=True)
        out = Path(tempfile.mkdtemp(prefix="playthrough-", dir=ROOT / "builds"))
    godot = shutil.which(args.godot) or args.godot
    with tempfile.TemporaryDirectory(prefix="waa-play-") as temp:
        results = play(str(Path(godot).resolve()), Path(temp).resolve(), out)
    report = {
        "passed": all(r["passed"] for r in results.values()),
        "scope": "Headless source project with synthetic input at 60 fixed FPS",
        "seed": SEED,
        "timing": "Machine runtime only. Player pacing and enjoyment require human playtests.",
        "physical_controllers": "not_tested",
        "checks_passed": sum(r.get("checks", 0) for r in results.values()),
        "results": results,
    }
    path = out / "report.json"
    path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(path)
    return 0 if report["passed"] else 1


if __name__ == "__main__":
    sys.exit(main())
