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
- RUNNABLE.md — configuration-based runnable candidates and verified executions.

## Dataset and inventory

The supplied dataset was extracted and scanned locally. The inventory identified 430 top-level repositories; 285 met the 5% TypeScript-related-file threshold. The scan counted .ts, .tsx, .mts, and .cts files. Hidden files were excluded by the scan method. Of the 285 qualifying repositories, 273 had a root package.json with at least one npm script. These 273 are configuration-based runnable candidates, not individually verified executions. Three selected repositories were copied into a temporary Codespace workspace and successfully tested. The dataset and temporary repository copies are not included in this repository.

## Executed repositories
The following repositories were successfully executed:

- Chakroun-Anas-turbo-console-log
- sql-formatter-org-sql-formatter
- VSCodeVim-Vim

See [RUNNABLE.md](RUNNABLE.md) for execution details and the full candidate list.

## Task 3: Property-based testing

The Task 3 CSV contains 602 file entries: 20 passing property-test cases and 582 entries marked NOT_TESTED. The implemented tests exercised 17 distinct functions across the three executed repositories, with 100 generated cases per property (2,000 generated cases total). The tests cover selected functions; they do not satisfy complete function-level testing of every TypeScript file. The CSV distinguishes tested functions from files that were not tested.

## Task 4: Race-condition analysis

Seven source entries were reviewed and recorded in task4/race-results.csv. One race condition was dynamically reproduced in VSCodeVim-Vim/src/jumps/jumpTracker.ts using a fast-check scheduler test. The defect involves overlapping history navigations incorrectly recording a jump because of a shared suppression flag. The test and reproduction instructions are included in task4/. The production code was not modified. The other reviewed paths did not produce confirmed races; this does not prove they are race-free.

## Scope and limitations

The results document what was actually executed and observed. A passing property test does not establish correctness for all possible inputs, and a static race review does not prove the absence of concurrency defects.