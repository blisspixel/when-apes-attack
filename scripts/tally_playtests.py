#!/usr/bin/env python3
"""Tally structured GitHub playtest issues against the ROADMAP Wave 1 decision rules.

Keeps human verdicts strictly separate from synthetic CI receipts.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
from collections import Counter
from pathlib import Path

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
        if heading in fields:
            raise ValueError(f"Repeated form field: {heading}")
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

    solo_both = pair_both = 0
    builds: set[str] = set()
    review: set[int] = set()
    forms = [issue for issue in issues if _is_playtest_issue(issue)]
    numbers = Counter(issue.get("number") for issue in forms)
    for issue in forms:
        num = issue.get("number")
        if type(num) is not int or num <= 0:
            raise ValueError("A playtest requires a positive issue number")
        try:
            fields = parse_form_body(issue.get("body") or "")
        except ValueError:
            review.add(num)
            continue
        group = fields.get("first special delivery playtest?", "").lower()
        stuck = fields.get("any unrecoverable stuck state?", "").lower()
        if stuck and stuck not in ("none", "n/a") and num not in stuck_issues:
            stuck_issues.append(num)
        if numbers[num] != 1:
            review.add(num)
            continue
        if group == "other session":
            continue
        if (
            group not in ("first solo visit", "first pair visit")
            or not fields.get("build version")
            or not fields.get("mode or trial variant")
            or stuck not in ("none", "describe below")
        ):
            review.add(num)
            continue
        finished = fields.get("finished without coaching?", "").lower()
        explained = fields.get(
            "could explain the main shortcut / counter mechanic?", ""
        ).lower()
        retry = fields.get("voluntarily chose another run?", "").lower()
        divided = fields.get(
            "did a 2-player pair deliberately divide jobs?", ""
        ).lower()
        swapped = fields.get("did the pair swap jobs at least once?", "").lower()
        choices = {"yes", "no"}
        if group == "first pair visit":
            if divided not in choices or swapped not in choices:
                review.add(num)
                continue
            pair_total += 1
            pair_divided += _is_yes(divided)
            pair_both += _is_yes(divided) and _is_yes(swapped)
            pair_retry += _is_yes(retry)
        else:
            if not {finished, explained, retry} <= choices or {divided, swapped} != {
                "solo run"
            }:
                review.add(num)
                continue
            solo_total += 1
            solo_finished += _is_yes(finished)
            solo_explained += _is_yes(explained)
            solo_both += _is_yes(finished) and _is_yes(explained)
            solo_retry += _is_yes(retry)
        builds.add(fields["build version"])
        counted.append(num)

    rules = {
        "solo_finished_uncoached_4_of_5": {
            "passed": solo_total >= 5 and solo_finished * 5 >= 4 * solo_total,
            "yes": solo_finished,
            "total": solo_total,
            "target": "4/5",
        },
        "solo_explained_shortcut_4_of_5": {
            "passed": solo_total >= 5 and solo_explained * 5 >= 4 * solo_total,
            "yes": solo_explained,
            "total": solo_total,
            "target": "4/5",
        },
        "solo_voluntary_retry_3_of_5": {
            "passed": solo_total >= 5 and solo_retry * 5 >= 3 * solo_total,
            "yes": solo_retry,
            "total": solo_total,
            "target": "3/5",
        },
        "pair_divided_jobs_2_of_3": {
            "passed": pair_total >= 3 and pair_divided * 3 >= 2 * pair_total,
            "yes": pair_divided,
            "total": pair_total,
            "target": "2/3",
        },
        "solo_finished_and_explained": {
            "passed": solo_total >= 5 and solo_both * 5 >= 4 * solo_total,
            "yes": solo_both,
            "total": solo_total,
            "target": "4/5",
        },
        "pair_divided_and_swapped": {
            "passed": pair_total >= 3 and pair_both * 3 >= 2 * pair_total,
            "yes": pair_both,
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
    if stuck_issues:
        verdict = "blocked_by_stuck_state"
    elif total == 0:
        verdict = "not_run"
    elif (
        len(builds) == 1
        and not review
        and all(rule["passed"] for rule in rules.values())
    ):
        verdict = "wave1_targets_met"
    else:
        verdict = "in_progress"

    return {
        "human_fun_verdict": verdict,
        "submissions_total": total,
        "issue_numbers": counted,
        "builds_total": len(builds),
        "review_issue_numbers": sorted(review),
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
        f"- **Distinct builds (use one per decision):** `{report['builds_total']}`",
        f"- **Pair sessions:** `{report['pair']['total']}`",
        "",
        "Review before deciding: "
        + (", ".join(f"#{n}" for n in report["review_issue_numbers"]) or "none"),
        "",
        "| ROADMAP Wave 1 Rule | Observed | Target | Met |",
        "| --- | --- | --- | --- |",
    ]
    for key, label in (
        ("solo_finished_uncoached_4_of_5", "Solo finished uncoached"),
        ("solo_explained_shortcut_4_of_5", "Solo explained shortcut"),
        ("solo_finished_and_explained", "Same player did both"),
        ("solo_voluntary_retry_3_of_5", "Solo voluntary retry"),
        ("pair_divided_jobs_2_of_3", "Pair divided jobs"),
        ("pair_divided_and_swapped", "Same pair divided and swapped"),
        ("zero_unrecoverable_stuck_states", "Unrecoverable stuck states"),
    ):
        rule = rules[key]
        observed = (
            len(rule["issues"])
            if "issues" in rule
            else f"{rule['yes']}/{rule['total']}"
        )
        met = "yes" if rule["passed"] else "no"
        lines.append(f"| {label} | {observed} | {rule['target']} | {met} |")
    return "\n".join(lines)


def _fetch_github_issues(repo: str) -> list[dict]:
    if not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repo):
        raise ValueError("Expected owner/repository")
    out = subprocess.check_output(
        [
            "gh",
            "api",
            "--paginate",
            "--slurp",
            f"repos/{repo}/issues?state=all&per_page=100",
        ],
        encoding="utf-8",
    )
    return [
        issue
        for page in json.loads(out)
        for issue in page
        if "pull_request" not in issue
    ]


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--input",
        type=Path,
        help="Read issue list JSON from disk instead of calling gh.",
    )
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
