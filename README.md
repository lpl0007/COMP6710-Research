# COMP 6710 Research Project

This repository contains the work for the COMP 6710 research project on TypeScript-based Visual Studio Code extensions.

## Project workflow

1. TypeScript language and tooling familiarization.
2. Dataset inventory: identify repositories with at least 5% TypeScript-related files and evaluate execution.
3. Property-based testing using fast-check.
4. Race-condition detection methodology based on the fast-check scheduler tutorial.

## Repository structure

- task2/ — repository inventory, execution evidence, and Task 2 results.
- task3/ — fast-check results and the Task 3 CSV.
- task4/ — race-condition analysis, notes, and the Task 4 CSV.
- docs/ — research notes and methodology.
- RUNNABLE.md — configuration-based candidates and previously recorded execution notes.

## Dataset and inventory

The preserved Task 2 inventory records 430 repositories, of which 285 meet
the 5% TypeScript threshold. Of the 285 qualifying rows, 275 have a root
`package.json` and 273 have at least one npm script. The latter are
configuration-based candidates, not individually verified executions.
These are historical inventory results; they have not been independently
recomputed in Codespaces because the original dataset is on the user's local
Windows machine and is not included in this repository.

## Selected repositories
The following source checkouts were used for focused Task 3 property tests;
VSCodeVim was also used for the Task 4 race investigation:

- Chakroun-Anas-turbo-console-log
- sql-formatter-org-sql-formatter
- VSCodeVim-Vim

See [RUNNABLE.md](RUNNABLE.md) for the recorded historical full-suite counts
and complete candidate list. The focused Task 3/4 runs, commands, seeds, and
console logs are documented in
[Task 3 execution evidence](task3/EXECUTION_EVIDENCE.md) and
[Task 4 execution evidence](task4/EXECUTION_EVIDENCE.md).

## Task 3: Property-based testing

The Task 3 CSV contains 605 data rows: 23 passing property-test entries and
582 entries marked `NOT_TESTED`. The tests exercised 18 distinct functions
with seed 6710 and 100 runs per property configured in the committed test
sources. The 2,300-case total is derived from 23 passing properties times
100 configured runs; the runner logs do not print the seed or generated-case
total. These are focused experiments, not complete function-level testing of
every TypeScript file. `NOT_TESTED` is an extra status beyond the assignment's
`Passed`/`Failed` values, retained to identify uncovered files without
mislabeling them as failures. See [the report](docs/RESEARCH_REPORT.md) for
methodology and limitations.

## Task 4: Race-condition analysis

Seven source entries were reviewed and recorded in
`task4/race-results.csv`. One race condition was dynamically reproduced in
VSCodeVim-Vim's `JumpTracker`. The committed test source configures fast-check
seed 6710; the runner log does not print it. The test asserts the unexpected
jump-history entry, so a passing test means the defect was reproduced, not
fixed. The production implementation was not changed. The other reviewed
paths did not produce confirmed races; this does not prove they are race-free.

## Scope and limitations

The results document what was actually executed and observed. A passing property test does not establish correctness for all possible inputs, and a static race review does not prove the absence of concurrency defects.