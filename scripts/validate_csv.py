#!/usr/bin/env python3
"""Validate Task 2-4 CSV schemas and cross-report counts."""

import csv
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCHEMAS = {
    "task3/task3-results.csv": [
        "FilePath", "TestCaseName", "FunctionName", "Status",
        "ExpectedValue", "ProvidedValue", "ErrorMessage",
        "FailureCategory", "InputParamater",
    ],
    "task3/task3-coverage.csv": [
        "FilePath", "CoverageStatus", "Reason",
    ],
    "task3/task3-results-archive.csv": [
        "FilePath", "TestCaseName", "FunctionName", "Status",
        "ExpectedValue", "ProvidedValue", "ErrorMessage",
        "FailureCategory", "InputParamater",
    ],
    "task4/race-results.csv": [
        "FilePath", "Found", "Location", "ObservedConsequence",
    ],
}
VALID_TASK3 = {"Passed", "Failed"}
VALID_ARCHIVE_TASK3 = VALID_TASK3 | {"NOT_TESTED"}
errors = []

def read_csv(relative: str):
    path = ROOT / relative
    if not path.is_file():
        errors.append(f"missing file: {relative}")
        return None
    with path.open(newline="", encoding="utf-8-sig") as f:
        reader = csv.DictReader(f)
        rows = list(reader)
        if reader.fieldnames != SCHEMAS[relative]:
            errors.append(f"{relative}: unexpected headers {reader.fieldnames}")
        return rows

for relative in SCHEMAS:
    rows = read_csv(relative)
    if rows is None:
        continue
    for i, row in enumerate(rows, start=2):
        if any(value is None for value in row.values()):
            errors.append(f"{relative}:{i}: malformed row")
    if relative == "task3/task3-results.csv":
        bad = sorted(set(r["Status"] for r in rows) - VALID_TASK3)
        if bad:
            errors.append(f"{relative}: invalid statuses {bad}")
        exact = len(rows) - len({tuple(r.items()) for r in rows})
        if exact:
            errors.append(f"{relative}: {exact} duplicate rows")
    elif relative == "task3/task3-coverage.csv":
        bad = sorted(set(r["CoverageStatus"] for r in rows) - {"NOT_TESTED"})
        if bad:
            errors.append(f"{relative}: invalid coverage statuses {bad}")
        exact = len(rows) - len({tuple(r.items()) for r in rows})
        if exact:
            errors.append(f"{relative}: {exact} duplicate rows")
    elif relative == "task3/task3-results-archive.csv":
        bad = sorted(set(r["Status"] for r in rows) - VALID_ARCHIVE_TASK3)
        if bad:
            errors.append(f"{relative}: invalid archived statuses {bad}")
        exact = len(rows) - len({tuple(r.items()) for r in rows})
        if exact:
            errors.append(f"{relative}: {exact} duplicate rows")
    else:
        bad = sorted(set(r["Found"] for r in rows) - {"Y", "N"})
        if bad:
            errors.append(f"{relative}: invalid Found values {bad}")

task2_files = list((ROOT / "task2").glob("*Inventory*.csv"))
task3 = read_csv("task3/task3-results.csv")
task3_coverage = read_csv("task3/task3-coverage.csv")
task3_archive = read_csv("task3/task3-results-archive.csv")
task4 = read_csv("task4/race-results.csv")
if task3:
    counts = Counter(r["Status"] for r in task3)
    print("Task3 counts:", dict(counts),
          "distinct_pass_functions:", len({r["FunctionName"] for r in task3 if r["Status"] == "Passed"}))
if task3 is not None and task3_coverage is not None and task3_archive is not None:
    result_paths = {r["FilePath"] for r in task3}
    coverage_paths = {r["FilePath"] for r in task3_coverage}
    archive_tested = Counter(
        tuple(r[column] for column in SCHEMAS["task3/task3-results.csv"])
        for r in task3_archive if r["Status"] in VALID_TASK3
    )
    result_rows = Counter(
        tuple(r[column] for column in SCHEMAS["task3/task3-results.csv"])
        for r in task3
    )
    archive_untested_paths = {
        r["FilePath"] for r in task3_archive if r["Status"] == "NOT_TESTED"
    }
    if result_paths & coverage_paths:
        errors.append("Task 3 result and coverage file paths overlap")
    if archive_tested != result_rows:
        errors.append("Task 3 result rows do not match tested rows in archive")
    if archive_untested_paths != coverage_paths:
        errors.append("Task 3 coverage paths do not match untested archive rows")
    if len(task3_archive) != len(task3) + len(task3_coverage):
        errors.append("Task 3 archive count differs from result plus coverage counts")
    print(f"Task3 coverage: {len(task3_coverage)} NOT_TESTED files; "
          f"archive: {len(task3_archive)} rows")
if task4:
    print("Task4 counts:", Counter(r["Found"] for r in task4))

if errors:
    print("CSV VALIDATION FAILED", file=sys.stderr)
    for error in errors:
        print("-", error, file=sys.stderr)
    sys.exit(1)
print("CSV validation passed")
