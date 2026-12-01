#!/usr/bin/env python3
"""Find TypeScript source lines that may merit race-condition review."""

import csv
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REPO_ROOT = ROOT / "research-repos"
OUTPUT = ROOT / "task4" / "race-candidates.csv"

PATTERNS = [
    ("async_function", re.compile(r"\basync\b")),
    ("await", re.compile(r"\bawait\b")),
    ("promise", re.compile(r"\bPromise\b|\.(?:then|catch|finally)\s*\(")),
    ("timer", re.compile(r"\b(?:setTimeout|setInterval|setImmediate|queueMicrotask)\s*\(")),
    ("event_registration", re.compile(r"\.(?:on|once|addListener|addEventListener|subscribe)\s*\(")),
    ("event_removal", re.compile(r"\.(?:off|removeListener|removeEventListener|unsubscribe)\s*\(")),
    ("shared_state_assignment", re.compile(r"\bthis\.[A-Za-z_]\w*\s*(?:\+\+|--|[+\-*/]?=(?!=))")),
]

EXCLUDED_DIRS = {
    "node_modules", "out", "dist", "build", "coverage",
    ".vscode-test", ".git", "vendor"
}


def should_skip(path):
    return path.name.endswith(".d.ts") or any(
        part in EXCLUDED_DIRS for part in path.parts
    )


def main():
    rows = []
    scanned_files = 0
    repository_count = 0

    for repository in sorted(REPO_ROOT.iterdir()):
        if not repository.is_dir():
            continue
        repository_count += 1

        for source in repository.rglob("*"):
            if not source.is_file() or source.suffix not in {".ts", ".tsx"}:
                continue
            if should_skip(source):
                continue

            scanned_files += 1
            try:
                lines = source.read_text(encoding="utf-8").splitlines()
            except (UnicodeDecodeError, OSError):
                continue

            for line_number, line in enumerate(lines, start=1):
                for pattern_name, pattern in PATTERNS:
                    if pattern.search(line):
                        rows.append({
                            "Repository": repository.name,
                            "FilePath": source.relative_to(ROOT).as_posix(),
                            "Line": line_number,
                            "Pattern": pattern_name,
                            "SourceLine": line.strip(),
                        })

    with OUTPUT.open("w", newline="", encoding="utf-8") as csv_file:
        writer = csv.DictWriter(
            csv_file,
            fieldnames=[
                "Repository", "FilePath", "Line", "Pattern", "SourceLine"
            ],
        )
        writer.writeheader()
        writer.writerows(rows)

    print(f"Repositories scanned: {repository_count}")
    print(f"TypeScript implementation files scanned: {scanned_files}")
    print(f"Candidate lines recorded: {len(rows)}")
    print(f"Report written to: {OUTPUT.relative_to(ROOT)}")
    print("Candidates require manual review; they do not prove race conditions.")


if __name__ == "__main__":
    main()