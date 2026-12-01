# Task 3: Property-Based Testing

## Overview

This task applies fast-check property-based testing to selected TypeScript repositories from Task 2.

Three repositories were executed:

1. Chakroun-Anas-turbo-console-log
2. sql-formatter-org-sql-formatter
3. VSCodeVim-Vim

Property-based tests were added to each repository and executed using its existing test framework.

## Results

The `task3-results.csv` file contains:

- 14 passing property-test entries.
- 583 TypeScript files marked `NOT_TESTED`.
- 597 total rows.

The 14 passing entries represent 1,400 generated test cases across 11 functions.

`NOT_TESTED` means that a file was identified but was not covered by the completed property tests. It does not indicate a test failure.

## Usage

The committed `task3-results.csv` is the final Task 3 results file.

The report generator can recreate the CSV, but it requires local copies of the three executed repositories in the `research-repos/` directory at the project root. These repository copies are not included in this submission.

If the required repository copies are available, run the following command from the project root:

```bash
python3 task3/generate_task3_report.py
```

The generator scans the local repository copies and writes the results to `task3/task3-results.csv`.

## Limitations

Property-based tests were implemented for selected functions rather than every function in every TypeScript file. The `NOT_TESTED` entries document this limitation explicitly. Passing property tests demonstrate the tested properties for generated inputs; they do not prove correctness for all possible inputs.