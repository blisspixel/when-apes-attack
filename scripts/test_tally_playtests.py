"""Unit tests for the offline playtest issue tally script."""

from contextlib import redirect_stdout
import io
import json
from pathlib import Path
import tempfile
import unittest

if __package__:
    from . import tally_playtests as tally
else:
    import tally_playtests as tally


def _make_issue(
    num: int,
    *,
    mode: str = "Special Delivery",
    finished: str = "Yes",
    explained: str = "Yes",
    retry: str = "Yes",
    divided: str = "Solo run",
    stuck: str = "None",
    label: str = "playtest",
) -> dict:
    body = f"""### Build version

0.17.0

### Mode or trial variant

{mode}

### Finished without coaching?

{finished}

### Could explain the main shortcut / counter mechanic?

{explained}

### Voluntarily chose another run?

{retry}

### Did a 2-player pair deliberately divide jobs?

{divided}

### Any unrecoverable stuck state?

{stuck}
"""
    return {
        "number": num,
        "title": f"Playtest: v0.17.0 ({mode})",
        "labels": [{"name": label}] if label else [],
        "body": body,
    }


class TallyPlaytestsTest(unittest.TestCase):
    def test_zero_submissions_reports_not_run(self):
        res = tally.tally_issues([{"number": 1, "title": "Normal issue", "labels": [], "body": "hello"}])
        self.assertEqual(res["human_fun_verdict"], "not_run")
        self.assertEqual(res["submissions_total"], 0)
        self.assertIn("`not_run`", tally.format_markdown(res))

    def test_wave1_targets_met(self):
        issues = [
            _make_issue(1, finished="Yes", explained="Yes", retry="Yes"),
            _make_issue(2, finished="Yes", explained="Yes", retry="Yes"),
            _make_issue(3, finished="Yes", explained="Yes", retry="Yes"),
            _make_issue(4, finished="Yes", explained="Yes", retry="No"),
            _make_issue(5, finished="No", explained="No", retry="No"),
            _make_issue(6, mode="Campaign (2P Co-Op)", divided="Yes"),
            _make_issue(7, mode="Special Delivery Co-op", divided="Yes"),
            _make_issue(8, mode="Tree Cup Versus", divided="No"),
        ]
        res = tally.tally_issues(issues)
        self.assertEqual(res["human_fun_verdict"], "wave1_targets_met")
        self.assertEqual(res["solo"]["total"], 5)
        self.assertEqual(res["pair"]["total"], 3)
        self.assertTrue(all(r["passed"] for r in res["rules"].values()))

    def test_stuck_state_blocks_wave(self):
        issues = [_make_issue(9, stuck="Describe below")]
        res = tally.tally_issues(issues)
        self.assertEqual(res["human_fun_verdict"], "blocked_by_stuck_state")
        self.assertEqual(res["rules"]["zero_unrecoverable_stuck_states"]["issues"], [9])

    def test_partial_and_malformed_ignored_safely(self):
        issues = [
            {"number": 10, "title": "Playtest: empty", "labels": [{"name": "playtest"}], "body": ""},
            _make_issue(11, label="", mode="Special Delivery", finished="Yes", explained="No", retry="Yes"),
        ]
        with tempfile.TemporaryDirectory() as tmp:
            p = Path(tmp) / "issues.json"
            p.write_text(json.dumps(issues), encoding="utf-8")
            with redirect_stdout(io.StringIO()):
                self.assertEqual(tally.main(["--input", str(p), "--json"]), 0)
        res = tally.tally_issues(issues)
        self.assertEqual(res["submissions_total"], 1)
        self.assertEqual(res["human_fun_verdict"], "in_progress")


if __name__ == "__main__":
    unittest.main()
