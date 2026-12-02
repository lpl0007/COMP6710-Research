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
    "task4/race-results.csv": [
        "FilePath", "Found", "Location", "ObservedConsequence",
    ],
}
VALID_TASK3 = {"Passed", "Failed", "PASS", "FAIL", "NOT_TESTED",
               "NOT_TESTABLE", "BLOCKED", "ERROR"}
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
    if relative.startswith("task3"):
        bad = sorted(set(r["Status"] for r in rows) - VALID_TASK3)
        if bad:
            errors.append(f"{relative}: invalid statuses {bad}")
        exact = len(rows) - len({tuple(r.items()) for r in rows})
        if exact:
            errors.append(f"{relative}: {exact} duplicate rows")
    else:
        bad = sorted(set(r["Found"] for r in rows) - {"Y", "N"})
        if bad:
            errors.append(f"{relative}: invalid Found values {bad}")

task2_files = list((ROOT / "task2").glob("*Inventory*.csv"))
task3 = read_csv("task3/task3-results.csv")
task4 = read_csv("task4/race-results.csv")
if task3:
    counts = Counter(r["Status"] for r in task3)
    print("Task3 counts:", dict(counts),
          "distinct_pass_functions:", len({r["FunctionName"] for r in task3 if r["Status"] == "Passed"}))
if task4:
    print("Task4 counts:", Counter(r["Found"] for r in task4))

if errors:
    print("CSV VALIDATION FAILED", file=sys.stderr)
    for error in errors:
        print("-", error, file=sys.stderr)
    sys.exit(1)
print("CSV validation passed")
