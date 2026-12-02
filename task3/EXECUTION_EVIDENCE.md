# Task 3 — Focused Execution Evidence

## Environment and method

Executed on 2026-12-02 UTC in the Codespaces Linux environment with Node.js
v24.22.2 and Yarn 1.22.22. The checked-out source repositories and their
already-installed dependencies were used; no dataset download or full
repository sweep was performed.

All property files configure fast-check with seed `6710` and 100 runs per
property. The current source-checkout dependency versions are:

| Repository | fast-check |
|---|---:|
| Chakroun-Anas-turbo-console-log | 2.25.0 |
| sql-formatter-org-sql-formatter | 2.25.0 |
| VSCodeVim-Vim | 3.23.2 |

## Commands and outcomes

Run each command from the project root. Exit status was 0 for each command.

| Repository | Command | Result |
|---|---|---|
| Turbo Console Log | `cd research-repos/Chakroun-Anas-turbo-console-log && yarn mocha --require ts-node/register 'src/test/unit/property/*.property.test.ts'` | 4 property tests passed; 400 generated cases; 131 ms reported by Mocha. |
| SQL Formatter | `cd research-repos/sql-formatter-org-sql-formatter && yarn jest test/unit/regexAndPosition.property.test.ts test/unit/utils.property.test.ts test/unit/expandPhrases.property.test.ts --runInBand` | 3 suites and 15 property tests passed; 1,500 generated cases; 12.385 s reported by Jest. Selected-test coverage output: 94.54% statements, 85.29% branches, 96.15% functions, and 94.11% lines across the included source files. This is not whole-repository coverage. |
| VSCodeVim | `cd research-repos/VSCodeVim-Vim && yarn build-test && MOCHA_GREP='fast-check utility properties|Reproduces overlapping history navigation race' xvfb-run -a yarn test` | Test build succeeded; 5 selected tests passed, including 4 properties (400 generated cases) and the race scheduler property (100 generated schedules). VS Code 1.148.0 was already installed. |

Across Task 3, 23 property assertions passed for 2,300 generated cases.
There were no property failures or counterexamples in these final seeded
runs. A passing property is evidence only for the stated property and
generated examples; it is not a proof of general correctness.

## Retained console output

- [`turbo-property-seed6710.log`](execution-logs/turbo-property-seed6710.log)
- [`sql-property-seed6710.log`](execution-logs/sql-property-seed6710.log)
- [`vscodevim-property-race-seed6710-final.log`](execution-logs/vscodevim-property-race-seed6710-final.log)

The VSCodeVim run emitted DBus and extension-host warnings in this Linux
environment but exited successfully with all selected tests passing.

## Scope and limitations

The runs cover only the listed properties in three selected repositories.
The 582 `NOT_TESTED` rows in `task3-results.csv` remain untested. The fixed
seed makes these generated runs repeatable; it does not imply exhaustive
input coverage. The older `generate_task3_report.py` is disabled because it
previously assigned `Passed` from a static map without executing the tests.
