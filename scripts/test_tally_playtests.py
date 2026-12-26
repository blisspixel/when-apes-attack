"""Unit tests for the offline playtest issue tally script."""

import io
import json
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest.mock import patch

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
    swapped: str | None = None,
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

### First Special Delivery playtest?

{"First solo visit" if divided == "Solo run" else "First pair visit"}

### Did a 2-player pair deliberately divide jobs?

{divided}

### Did the pair swap jobs at least once?

{swapped if swapped is not None else divided}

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
        res = tally.tally_issues(
            [{"number": 1, "title": "Normal issue", "labels": [], "body": "hello"}]
        )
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
            _make_issue(6, mode="Special Delivery (2P Co-Op)", divided="Yes"),
            _make_issue(7, mode="Special Delivery Co-op", divided="Yes"),
            _make_issue(8, mode="Special Delivery", divided="No"),
        ]
        res = tally.tally_issues(issues)
        self.assertEqual(res["human_fun_verdict"], "wave1_targets_met")
        self.assertEqual(res["solo"]["total"], 5)
        self.assertEqual(res["pair"]["total"], 3)
        self.assertTrue(all(r["passed"] for r in res["rules"].values()))

    def test_same_people_must_meet_both_goals(self):
        solo = [_make_issue(i) for i in range(1, 4)]
        solo += [_make_issue(4, explained="No"), _make_issue(5, finished="No")]
        pairs = [
            _make_issue(6, divided="Yes"),
            _make_issue(7, divided="Yes", swapped="No"),
            _make_issue(8, divided="No", swapped="Yes"),
        ]
        report = tally.tally_issues(solo + pairs)
        self.assertEqual(report["human_fun_verdict"], "in_progress")
        self.assertEqual(report["rules"]["solo_finished_and_explained"]["yes"], 3)
        self.assertEqual(report["rules"]["pair_divided_and_swapped"]["yes"], 1)
        self.assertIn("3/5", tally.format_markdown(report))

    def test_rates_and_minimum_group_sizes(self):
        issues = [_make_issue(i) for i in range(1, 5)]
        issues.extend(_make_issue(i, divided="Yes") for i in (5, 6))
        self.assertEqual(tally.tally_issues(issues)["human_fun_verdict"], "in_progress")
        issues.extend(
            _make_issue(i, finished="No", explained="No", retry="No")
            for i in range(7, 13)
        )
        issues.extend(_make_issue(i, divided="No") for i in range(13, 17))
        report = tally.tally_issues(issues)
        self.assertEqual(report["human_fun_verdict"], "in_progress")
        self.assertFalse(
            any(rule["passed"] for rule in report["rules"].values() if "yes" in rule)
        )

    def test_ambiguous_submissions_need_review(self):
        issue = _make_issue(4)
        issue["body"] += "\n### Finished without coaching?\nNo"
        other = _make_issue(5)
        other["body"] = other["body"].replace("First solo visit", "Other session")
        legacy = _make_issue(6)
        legacy["body"] = legacy["body"].replace("First solo visit", "_No response_")
        issues = [
            _make_issue(1),
            _make_issue(1),
            _make_issue(2, retry="N/A"),
            issue,
            other,
            legacy,
        ]
        report = tally.tally_issues(issues)
        self.assertEqual(report["review_issue_numbers"], [1, 2, 4, 6])
        self.assertEqual(report["submissions_total"], 0)
        self.assertIn("#6", tally.format_markdown(report))
        with self.assertRaises(ValueError):
            tally.tally_issues([_make_issue(0)])

    def test_all_pages_and_no_cross_build_verdict(self):
        solo = [_make_issue(i) for i in range(1, 6)]
        pairs = [_make_issue(i, divided="Yes") for i in range(6, 9)]
        pairs[0]["body"] = pairs[0]["body"].replace("0.17.0", "0.18.0")
        pages = [solo, pairs + [dict(_make_issue(9), pull_request={})]]
        with patch.object(
            tally.subprocess, "check_output", return_value=json.dumps(pages)
        ) as gh:
            issues = tally._fetch_github_issues("owner/repo")
            self.assertIn("--paginate", gh.call_args.args[0])
        self.assertEqual(len(issues), 8)
        self.assertEqual(tally.tally_issues(issues)["human_fun_verdict"], "in_progress")
        with self.assertRaises(ValueError):
            tally._fetch_github_issues("not-a-repo")

    def test_stuck_state_blocks_wave(self):
        issues = [_make_issue(9, stuck="Describe below")]
        res = tally.tally_issues(issues)
        self.assertEqual(res["human_fun_verdict"], "blocked_by_stuck_state")
        self.assertEqual(res["rules"]["zero_unrecoverable_stuck_states"]["issues"], [9])

    def test_partial_and_malformed_ignored_safely(self):
        issues = [
            {
                "number": 10,
                "title": "Playtest: empty",
                "labels": [{"name": "playtest"}],
                "body": "",
            },
            _make_issue(
                11,
                label="",
                mode="Special Delivery",
                finished="Yes",
                explained="No",
                retry="Yes",
            ),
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
