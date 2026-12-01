# Task 3: Property-Based Testing

## Overview

This task applies fast-check property-based testing to selected TypeScript repositories from Task 2.

Three repositories were executed:

1. Chakroun-Anas-turbo-console-log
2. sql-formatter-org-sql-formatter
3. VSCodeVim-Vim

Property-based tests were added to each repository and executed using its existing test framework.

## Results

The generated `task3-results.csv` contains:

- 14 passing property-test entries.
- 583 TypeScript files marked `NOT_TESTED`.
- 597 total rows.

The 14 passing entries represent 1,400 generated test cases across 11 functions.

`NOT_TESTED` means that a file was identified but was not covered by the completed property tests. It does not indicate a test failure.

## Usage

From the project root, run:

```bash
python3 task3/generate_task3_report.py