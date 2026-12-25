#!/usr/bin/env python3
"""Tally structured GitHub playtest issues against the ROADMAP Wave 1 decision rules.

Keeps human verdicts strictly separate from synthetic CI receipts.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import re
import subprocess
import sys

SECTION_RE = re.compile(r"^###\s+(.+?)\s*$", re.MULTILINE)


def parse_form_body(body: str) -> dict[str, str]:
    """Extract GitHub Issue Form heading -> answer value pairs."""
    if not body:
        return {}
    matches = list(SECTION_RE.finditer(body))
    fields: dict[str, str] = {}
    for idx, match in enumerate(matches):
        heading = match.group(1).strip().lower()
        start = match.end()
        end = matches[idx + 1].start() if idx + 1 < len(matches) else len(body)
        val = body[start:end].strip()
        if val == "_No response_":
            val = ""
        fields[heading] = val
    return fields


def _is_yes(val: str) -> bool:
    return val.strip().lower() == "yes"


def _is_playtest_issue(issue: dict) -> bool:
    labels = {str(lbl.get("name", "")).lower() for lbl in issue.get("labels", [])}
    if "playtest" in labels:
        return True
    title = str(issue.get("title", ""))
    return title.lower().startswith("playtest:")


def tally_issues(issues: list[dict]) -> dict:
    solo_total = 0
    solo_finished = 0
    solo_explained = 0
    solo_retry = 0
    pair_total = 0
    pair_divided = 0
    pair_retry = 0
    stuck_issues: list[int] = []
    counted: list[int] = []

    for issue in issues:
        if not _is_playtest_issue(issue):
            continue
        fields = parse_form_body(str(issue.get("body", "")))
        if not fields:
            continue
        num = int(issue.get("number", 0))
        counted.append(num)

        stuck_val = fields.get("any unrecoverable stuck state?", "").strip().lower()
        if stuck_val.startswith("describe") or (stuck_val and stuck_val not in ("none", "n/a")):
            stuck_issues.append(num)

        pair_val = fields.get("did a 2-player pair deliberately divide jobs?", "").strip().lower()
        mode_val = fields.get("mode or trial variant", "").strip().lower()
        is_pair = pair_val in ("yes", "no") or "co-op" in mode_val or "versus" in mode_val or "2p" in mode_val
        if is_pair:
            pair_total += 1
            if _is_yes(pair_val):
                pair_divided += 1
            if _is_yes(fields.get("voluntarily chose another run?", "")):
                pair_retry += 1
        else:
            solo_total += 1
            if _is_yes(fields.get("finished without coaching?", "")):
                solo_finished += 1
            if _is_yes(fields.get("could explain the main shortcut / counter mechanic?", "")):
                solo_explained += 1
            if _is_yes(fields.get("voluntarily chose another run?", "")):
                solo_retry += 1

    rules = {
        "solo_finished_uncoached_4_of_5": {
            "passed": solo_total >= 5 and solo_finished >= 4,
            "yes": solo_finished,
            "total": solo_total,
            "target": "4/5",
        },
        "solo_explained_shortcut_4_of_5": {
            "passed": solo_total >= 5 and solo_explained >= 4,
            "yes": solo_explained,
            "total": solo_total,
            "target": "4/5",
        },
        "solo_voluntary_retry_3_of_5": {
            "passed": solo_total >= 5 and solo_retry >= 3,
            "yes": solo_retry,
            "total": solo_total,
            "target": "3/5",
        },
        "pair_divided_jobs_2_of_3": {
            "passed": pair_total >= 3 and pair_divided >= 2,
            "yes": pair_divided,
            "total": pair_total,
            "target": "2/3",
        },
        "zero_unrecoverable_stuck_states": {
            "passed": len(stuck_issues) == 0,
            "issues": stuck_issues,
            "target": "0",
        },
    }
    total = len(counted)
    if total == 0:
        verdict = "not_run"
    elif stuck_issues:
        verdict = "blocked_by_stuck_state"
    elif all(rule["passed"] for rule in rules.values()):
        verdict = "wave1_targets_met"
    else:
        verdict = "in_progress"

    return {
        "human_fun_verdict": verdict,
        "submissions_total": total,
        "issue_numbers": counted,
        "solo": {
            "total": solo_total,
            "finished_uncoached": solo_finished,
            "explained_shortcut": solo_explained,
            "voluntary_retry": solo_retry,
        },
        "pair": {
            "total": pair_total,
            "divided_jobs": pair_divided,
            "voluntary_retry": pair_retry,
        },
        "rules": rules,
    }


def format_markdown(report: dict) -> str:
    rules = report["rules"]
    lines = [
        "# Playtest Tally (Human Evidence Only)",
        "",
        f"- **human_fun_verdict:** `{report['human_fun_verdict']}`",
        f"- **Structured submissions:** `{report['submissions_total']}`",
        f"- **Solo sessions:** `{report['solo']['total']}`",
        f"- **Pair sessions:** `{report['pair']['total']}`",
        "",
        "| ROADMAP Wave 1 Rule | Observed | Target | Met |",
        "| --- | --- | --- | --- |",
        f"| Solo finished uncoached | {rules['solo_finished_uncoached_4_of_5']['yes']}/{rules['solo_finished_uncoached_4_of_5']['total']} | 4/5 | {'yes' if rules['solo_finished_uncoached_4_of_5']['passed'] else 'no'} |",
        f"| Solo explained shortcut | {rules['solo_explained_shortcut_4_of_5']['yes']}/{rules['solo_explained_shortcut_4_of_5']['total']} | 4/5 | {'yes' if rules['solo_explained_shortcut_4_of_5']['passed'] else 'no'} |",
        f"| Solo voluntary retry | {rules['solo_voluntary_retry_3_of_5']['yes']}/{rules['solo_voluntary_retry_3_of_5']['total']} | 3/5 | {'yes' if rules['solo_voluntary_retry_3_of_5']['passed'] else 'no'} |",
        f"| Pair divided jobs | {rules['pair_divided_jobs_2_of_3']['yes']}/{rules['pair_divided_jobs_2_of_3']['total']} | 2/3 | {'yes' if rules['pair_divided_jobs_2_of_3']['passed'] else 'no'} |",
        f"| Unrecoverable stuck states | {len(rules['zero_unrecoverable_stuck_states']['issues'])} | 0 | {'yes' if rules['zero_unrecoverable_stuck_states']['passed'] else 'no'} |",
    ]
    return "\n".join(lines)


def _fetch_github_issues(repo: str) -> list[dict]:
    out = subprocess.check_output(
        [
            "gh",
            "issue",
            "list",
            "-R",
            repo,
            "--state",
            "all",
            "--limit",
            "200",
            "--json",
            "number,title,body,labels,createdAt",
        ],
        text=True,
    )
    return json.loads(out)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, help="Read issue list JSON from disk instead of calling gh.")
    parser.add_argument("--repo", default="blisspixel/when-apes-attack")
    parser.add_argument("--json", action="store_true", dest="as_json")
    args = parser.parse_args(argv)

    if args.input:
        issues = json.loads(args.input.read_text(encoding="utf-8"))
    else:
        issues = _fetch_github_issues(args.repo)
    report = tally_issues(issues)
    if args.as_json:
        print(json.dumps(report, indent=2))
    else:
        print(format_markdown(report))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
