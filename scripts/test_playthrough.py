"""Exercise the playthrough CLI without installing Godot."""

import io
import json
import subprocess
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path
from unittest.mock import patch

if __package__:
    from . import playthrough
else:
    import playthrough


class PlaythroughTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        self.out = self.root / "new results"
        self.args = ["--godot", "example-engine", "--out", str(self.out)]
        (self.root / "game/.godot").mkdir(parents=True)
        (self.root / "game/project.godot").touch()
        (self.root / "scripts").mkdir()
        for name in {run.split("_")[0] for run in playthrough.SCRIPTS}:
            (self.root / f"scripts/verify_{name}.gd").touch()
        self.enterContext(patch.object(playthrough, "ROOT", self.root))
        self.runner = self.enterContext(
            patch.object(subprocess, "run", side_effect=self.engine)
        )
        self.enterContext(redirect_stdout(io.StringIO()))
        self.enterContext(redirect_stderr(io.StringIO()))
        self.saves = {}
        self.logs = {}
        self.broken = None

    def engine(self, command, *, cwd, env, stdout, **kwargs):
        name = Path(stdout.name).stem
        self.work = cwd
        self.assertEqual(kwargs["check"], True)
        self.assertGreater(kwargs["timeout"], 0)
        self.assertEqual(Path(command[command.index("--path") + 1]), cwd / "game")
        self.assertTrue((cwd / "game/project.godot").exists())
        self.assertFalse((cwd / "game/.godot").exists())
        for key in ("APPDATA", "HOME", "XDG_DATA_HOME", "XDG_CONFIG_HOME"):
            self.assertTrue(Path(env[key]).is_relative_to(cwd))
        if name == "import":
            self.assertIn("--import", command)
            stdout.write(b"Godot Engine v4.8.stable.official")
            return
        self.assertIn("--fixed-fps", command)
        options = dict(arg.split("=", 1) for arg in command if "=" in arg)
        save = self.saves[name] = Path(options["--save-path"])
        self.assertTrue(save.is_relative_to(cwd))
        if name == "smoke":
            self.assertIn("--smoke-test", command)
            text = "".join(f"[SMOKE] Stage {n} OK: Jungle\n" for n in range(1, 7))
            text += "[SMOKE] ALL SYSTEMS GREEN!"
        elif name in playthrough.SCRIPTS:
            script = name.split("_")[0]
            self.assertIn(f"../scripts/verify_{script}.gd", command)
            self.assertEqual("--pair" in command, name == "campaign_pair")
            tag = playthrough.SCRIPTS[name]
            actions = ["test"]
            if tag == "CAMPAIGN":
                riders = 2 if name == "campaign_pair" else 1
                actions = self.campaign(riders)
            text = "".join(f"[{tag}] PASS {action}\n" for action in actions)
            if tag == "WHEELIE":
                text += self.retries()
            text += f"[{tag}] ALL CHECKS PASSED"
        else:
            self.assertIn(f"--verify-{name}", command)
            text = f"[{name.upper()}-VERIFY] ALL CHECKS PASSED"
            data = {
                "suite": playthrough.SUITES[name],
                "passed": True,
                "checks_passed": 1,
                "checks_total": 1,
                "checks": [{"name": "rally", "passed": True}],
            }
            if name == "chapter":
                save.write_text("saved")
                path = Path(options["--receipt-dir"]) / "chapter_receipt.json"
                data.update(
                    chapter_progression={"score": 42},
                    negative_twin={"locked_gate_blocks": 1},
                    museum_isolation={"checkpoint_file_identical": True},
                )
                replay = {"input_transitions": [1], "total_physics_frames": 60}
                path.with_name("chapter_replay.json").write_text(json.dumps(replay))
            elif name == "reopen":
                self.assertEqual(save.read_text(), "saved")
                path = Path(options["--reopen-out"])
                data["continue_campaign"] = {"resumed_score": 42}
            else:
                path = Path(options["--receipt-out"])
                data["devices"] = {"p1_initial": 4}
            if name == "chapter" and self.broken is not None:
                if self.broken == "missing":
                    stdout.write(text.encode())
                    return
                if self.broken == "invalid JSON":
                    path.write_text("{")
                    stdout.write(text.encode())
                    return
                if self.broken == "empty save":
                    save.write_bytes(b"")
                else:
                    data.update(self.broken)
            path.write_text(json.dumps(data))
        stdout.write(self.logs.get(name, text).encode())

    @staticmethod
    def campaign(riders):
        actions = []
        for act in range(1, 7):
            actions.append(f"Act {act} checkpoint, {riders} rider(s)")
            actions.append(
                f"Act {act} objective and boss, 10 kills, 3 lives, score 100"
            )
        actions[4:4] = ["Road finish P1", "Road finish P2"][:riders]
        return actions + ["All acts recorded", "Victory returns to title"]

    def test_incomplete_campaign_with_green_banner(self):
        actions = self.campaign(2)
        for i in range(len(actions)):
            with self.subTest(omitted=actions[i]):
                log = "".join(
                    f"[CAMPAIGN] PASS {a}\n" for a in actions if a != actions[i]
                )
                log += "[CAMPAIGN] ALL CHECKS PASSED"
                with self.assertRaisesRegex(ValueError, "Incomplete"):
                    playthrough.summarize("campaign_pair", log, None, None)
        with self.assertRaises(ValueError):
            playthrough.verify_campaign(self.campaign(1), 2)
        with self.assertRaises(ValueError):
            playthrough.verify_campaign(actions[::-1], 2)

    @staticmethod
    def retries():
        return "".join(
            f"[RETRY] {i + 1} {('key', 'pad')[i % 2]} "
            f"{(176, 146, 191)[i % 3]} 210 {int(i % 3 == 0)}\n"
            for i in range(100)
        )

    def test_wheelie_rejects_missing_duplicate_or_drifting_retries(self):
        text = self.retries()
        for broken in (
            text.split("\n", 1)[1],
            text.replace("2 pad", "1 pad", 1),
            text.replace("pad", "key", 1),
            text.replace("210 1", "210 0", 1),
            text.replace("210 0", "210 1", 1),
            text.replace("210", "211", 1),
            text.replace("210", "301"),
        ):
            log = "[WHEELIE] PASS test\n" + broken + "[WHEELIE] ALL CHECKS PASSED"
            with self.assertRaises(ValueError):
                playthrough.summarize("wheelie", log, None, None)

    def test_complete_and_isolated(self):
        self.assertEqual(playthrough.main(self.args), 0)
        self.assertFalse(self.work.exists())
        self.assertEqual(self.runner.call_count, 32)
        self.assertEqual(len(set(self.saves.values())), 28)
        report = json.loads((self.out / "report.json").read_text())
        self.assertTrue(report["passed"])
        self.assertEqual(report["checks_passed"], 59)
        self.assertNotEqual(self.saves["feedback"], self.saves["tools"])
        self.assertNotEqual(self.saves["pads"], self.saves["tools"])
        self.assertNotEqual(self.saves["wheelie"], self.saves["chapter"])
        self.assertEqual(report["results"]["wheelie"]["retries"], 100)
        self.assertEqual(self.saves["depot_resume"], self.saves["depot_save"])
        self.assertNotEqual(self.saves["chapter"], self.saves["depot_save"])
        self.assertEqual(self.saves["ghost"], self.saves["reentry"])
        self.assertEqual(report["results"]["chapter"]["progression"]["score"], 42)
        self.assertEqual(report["results"]["cup"]["actions"], ["rally"])
        self.assertEqual(
            report["results"]["reentry"]["receipt"], "reentry_receipt.json"
        )

    def test_missing_and_inconsistent_receipts(self):
        for broken in (
            "missing",
            "invalid JSON",
            "empty save",
            {"passed": False},
            {"checks_total": 0},
            {"checks_passed": 0},
            {"checks_passed": True},
            {"checks": [{"passed": False}]},
        ):
            with self.subTest(broken=broken):
                self.broken = broken
                self.assertEqual(playthrough.main(self.args[:2]), 1)
        for report in (self.root / "builds").glob("*/report.json"):
            results = json.loads(report.read_text())["results"]
            self.assertIn("skipped", results["reopen"])
            self.assertTrue(results["delivery"]["passed"])

    def test_log_errors_and_missing_markers(self):
        self.logs = {
            "original": "",
            "cup": "SCRIPT ERROR: x\n[CUP-VERIFY] ALL CHECKS PASSED",
            "smoke": "[SMOKE] ALL SYSTEMS GREEN!",
            "reentry": "[CUP-VERIFY] ALL CHECKS PASSED",
            "silverback": "[SILVERBACK] FAIL test\n[SILVERBACK] ALL CHECKS PASSED",
        }
        self.assertEqual(playthrough.main(self.args), 1)
        report = json.loads((self.out / "report.json").read_text())
        self.assertFalse(report["passed"])
        for name in self.logs:
            self.assertIn("error", report["results"][name])

    def test_import_timeout_and_stale_output(self):
        self.runner.side_effect = subprocess.TimeoutExpired("godot", 180)
        self.assertEqual(playthrough.main(self.args), 1)
        with self.assertRaises(SystemExit):
            playthrough.main(self.args)
        self.assertEqual(self.runner.call_count, 1)


if __name__ == "__main__":
    unittest.main()
