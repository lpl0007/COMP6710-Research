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

- 23 passing property-test entries.
- 582 TypeScript files marked `NOT_TESTED`.
- 605 total data rows (excluding the header).

The 23 passing entries represent 2,300 generated test cases across 18 distinct functions, with 100 generated cases per property.

`NOT_TESTED` means that a file was identified but was not covered by the completed property tests. It does not indicate a test failure.

## Function Inventory

The supplementary `function-inventory.csv` records function-like declarations identified through TypeScript AST analysis across the three executed repositories. It contains 4,394 declarations across 483 TypeScript files, including functions, arrow functions, methods, constructors, and accessors. The inventory documents the analysis scope; it does not mean every listed function received a property-based test.

## Reproducing Property-Test Sources

All six added property-test source files are preserved in this submission:

- Five standalone test files are in [`test-sources/`](test-sources/README.md).
- The additional SQL formatter `expandPhrases` test is preserved in `sql-formatter-expandPhrases-property-test.patch`.

The `test-sources/README.md` file documents the original repository paths and commands for restoring the five standalone test files.

To apply the additional SQL formatter patch, run this command from the root of a matching `sql-formatter-org-sql-formatter` checkout:

```bash
git apply ../../task3/sql-formatter-expandPhrases-property-test.patch
```

The three repository checkouts and their dependencies must be obtained separately; they are not included in this submission.

## Usage

The committed `task3-results.csv` is the final Task 3 results file.

The report generator requires local copies of all three executed repositories in the `research-repos/` directory at the project root. When those copies are available, run the following command from the main project root:

```bash
python3 task3/generate_task3_report.py
```

The generator scans the local repository copies and writes the results to `task3/task3-results.csv`.

## Limitations

Property-based tests were implemented for selected functions rather than every function in every TypeScript file. The `NOT_TESTED` entries document this limitation explicitly. Passing property tests demonstrate the tested properties for generated inputs; they do not prove correctness for all possible inputs.