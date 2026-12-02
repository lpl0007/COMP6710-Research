# Task 3: Property-Based Testing

## Overview

This task applies fast-check property-based testing to selected TypeScript repositories from Task 2.

Three repositories were tested:

1. Chakroun-Anas-turbo-console-log
2. sql-formatter-org-sql-formatter
3. VSCodeVim-Vim

Property-based tests were added to each repository and executed using its existing test framework.

## Results

The official [`task3-results.csv`](task3-results.csv) contains:

- 23 passing property-test entries.
- Only the assignment's allowed `Passed` or `Failed` values in `Status`.

The separate [`task3-coverage.csv`](task3-coverage.csv) lists 582 source files
that were not tested. The 23 result entries and 582 coverage entries account
for all 605 records in the prior combined report. The exact pre-split report
is preserved in [`task3-results-archive.csv`](task3-results-archive.csv); it
is an archive, not the official result CSV.

The 23 passing entries represent 2,300 generated cases across 18 functions.
The seed (`6710`) and 100 runs per property are configured in the committed
test sources; the total is derived from those settings and the passing test
counts, not printed in the logs. The exact commands, dependency versions,
environment, outcomes, and retained console logs are in
[`EXECUTION_EVIDENCE.md`](EXECUTION_EVIDENCE.md).

`NOT_TESTED` in the coverage manifest means no property test was executed for
that file. It does not indicate a test failure.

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

The committed `task3-results.csv` is the tested-results file. The legacy
`generate_task3_report.py` is intentionally disabled: it inferred `Passed`
from a static test map and would overwrite results without running tests. Do
not use it to regenerate results.

Check out the three repositories under `research-repos/` and install from
their committed lockfiles: run `npm ci` for Turbo Console Log and
`yarn install --frozen-lockfile` for SQL Formatter and VSCodeVim. The added
tests use the checked-out source and fast-check dependencies; the full
dataset is not required. Run the focused commands in
`EXECUTION_EVIDENCE.md`.

The official result file is `task3-results.csv`; untested-file coverage is in
`task3-coverage.csv`; and per-run console output is under `execution-logs/`.
`Passed` means the matching property test completed successfully in the
recorded run. An absent result row is not a pass; consult the coverage
manifest to see which identified files were not tested.

## Limitations

Property-based tests were implemented for selected functions rather than
every function in every TypeScript file. The coverage manifest documents this
limitation explicitly. Passing property tests demonstrate the tested
properties for the fixed seed and generated inputs; they do not prove
correctness for all possible inputs. No counterexample was produced in the
documented successful runs.