# COMP 6710 Research Report

## Abstract

This project examined a historical inventory of TypeScript-related
repositories, applied selected fast-check properties to three source
checkouts, and dynamically investigated one asynchronous history-navigation
race. The preserved inventory records 430 repositories and 285 meeting the
5% TypeScript threshold. The focused Task 3 runs passed 23 properties over
2,300 generated cases, a total derived from 23 properties and 100 runs
configured per property in the committed sources; runner logs do not print
the case total. The Task 4 scheduler test reproduced an unexpected
JumpTracker history entry under overlapping navigation. These results are
limited to the recorded inventory and selected code paths; the original
Windows dataset was not available for recomputation in Codespaces.

## Introduction and research questions

The project studies TypeScript-based Visual Studio Code extension
repositories and asks:

1. What does the preserved Task 2 inventory report about TypeScript
   prevalence and configuration-based execution candidates?
2. Do selected production functions satisfy specified invariants for
   generated inputs?
3. Can controlled promise scheduling reproduce an incorrect result when
   asynchronous navigation operations overlap?

The objective is evidence-based investigation, not a claim that the
results generalize to all TypeScript projects.

## Background

Property-based testing generates inputs from declared arbitraries and
checks invariants across those inputs. fast-check supplies generators,
shrinking, and asynchronous scheduling. A successful property run only
supports the tested invariant for the generated cases and runtime
configuration.

## Dataset and selection

The historical `task2/Task2-Inventory.csv` contains 430 unique repository
rows, with 285 marked as meeting the 5% TypeScript threshold (66.28%). The
preserved executable-check CSV contains those 285 qualifying rows; 275 have
a root `package.json`, and 273 have at least one npm script. Those 273 are
configuration-based candidates, not proof of installation, build, or test
success.

The source dataset resides on the user's local Windows machine and is not
present in Codespaces. The 430/285 values are preserved as historical
reported results and were not independently recomputed during the deadline
verification. Three selected source checkouts were available for the
focused Task 3 and Task 4 experiments: Turbo Console Log, SQL Formatter,
and VSCodeVim.

## Methodology

Task 3 adds properties to existing production functions in the three
selected checkouts. The committed property sources configure fast-check seed
`6710` and 100 runs per property; these settings are not printed in the
runner logs.
The generated inputs and expected invariants are implemented in the
preserved test sources. Focused commands, dependency versions, output logs,
and run scope are listed in
[`task3/EXECUTION_EVIDENCE.md`](../task3/EXECUTION_EVIDENCE.md).

Task 4 reviews asynchronous behavior and shared mutable state in selected
paths. A fast-check scheduler property invokes JumpTracker's actual
navigation method while controlling overlapping document-opening
operations. The test source, command, and output are described in
[`task4/EXECUTION_EVIDENCE.md`](../task4/EXECUTION_EVIDENCE.md). The
production implementation was not changed.

## Task 2 results

| Measure | Preserved result | Interpretation |
|---|---:|---|
| Repository inventory rows | 430 | Historical inventory; not recomputed in Codespaces |
| Repositories meeting the 5% threshold | 285 (66.28%) | Threshold-qualified, not necessarily executable |
| Qualifying rows with root `package.json` | 275 | Metadata availability only |
| Qualifying rows with at least one npm script | 273 | Configuration-based candidates only |
| Selected repositories used for experiments | 3 | Not a representative sample of all candidates |

Task 2 does not establish that all 285 threshold-qualified repositories are
runnable. The broader full-suite results in `RUNNABLE.md` are preserved as
previously recorded evidence; their original console logs were unavailable
and those suites were not rerun in the deadline verification.

## Task 3 results

The official [Task 3 results CSV](../task3/task3-results.csv) has 23 `Passed`
property entries and uses only the assignment's allowed `Passed` or `Failed`
status values. The separate [coverage manifest](../task3/task3-coverage.csv)
lists 582 untested source files; together, the result and coverage files
account for the 605 records in the archived
[combined CSV](../task3/task3-results-archive.csv). The 23 properties cover 18 distinct
functions. The committed sources configure 100 runs per property, so the
2,300-case total is derived from those settings and the 23 passing properties,
not directly printed by the logs. All 23 properties passed in the documented
runs. Untested files remain explicitly outside the completed experiment and
are not mislabeled as failures. The SQL Formatter
focused test run reported 94.54% statements, 85.29% branches, 96.15%
functions, and 94.11% lines across the source files included in that
selected run; this is not repository-wide coverage. No counterexample was
produced by the final successful Task 3 runs.

The CSV's `Passed` rows now match the executed test titles. The former
static report generator was disabled because it marked hard-coded entries
`Passed` without executing tests. The 582 entries in the separate coverage manifest remain explicitly outside
the completed experiment.

## Task 4 results

The official race-results CSV records seven reviewed entries: one `Y` and
six `N`. The `Y` is a dynamically reproduced race in
`VSCodeVim-Vim/src/jumps/jumpTracker.ts`. Overlapping history navigations
share a suppression boolean; an earlier completion can clear it while a
later operation remains pending, allowing a navigation event to be recorded
as an unexpected new jump.

The committed scheduler test source configures seed `6710` and 100 generated
schedules; the count is derived from the source settings, not printed in the
log. It passed because its assertion expects the unexpected history entry. This is
dynamic reproduction of the defect, not a fix. The final run emitted no new
failing counterexample. Each `N` means that no race was confirmed in the
reviewed path; it does not establish that the path is race-free.

## Comparative analysis and discussion

Task 3 validates deterministic functional invariants over generated inputs;
Task 4 explores ordering of asynchronous operations and checks for an
unexpected shared-state consequence. The properties passed, while the
scheduler experiment exposed a concrete failure mode. Neither result
supports a claim about all code in the three repositories, and neither
supports a population-wide conclusion about TypeScript projects.

The inventory, configuration screen, selected property tests, and scheduler
test answer different questions. A TypeScript threshold does not imply
project completeness or runnable status; package metadata does not prove
successful installation; passing selected properties do not prove general
correctness; and a dynamically reproduced race in one path does not estimate
race prevalence.

## Threats to validity and limitations

- The local 15 GB source dataset was not accessible from Codespaces.
  Inventory counts are historical records and have not been independently
  recomputed here.
- Three selected repositories and a limited set of functions and source
  paths do not represent all TypeScript repositories or all behavior in
  those checkouts.
- Fixed seeds make the reported generated runs reproducible but do not
  exhaust the input space or possible asynchronous schedules.
- The Task 4 test deliberately asserts the observed bug, so its successful
  test status is easy to misinterpret without the accompanying explanation.
- The full repository test-suite counts in `RUNNABLE.md` were not rerun for
  this deadline verification; their original raw logs are not included.
- Windows PowerShell 5.1 scripts and local dataset discovery remain
  unverified in this environment.

## Conclusion

The work provides reproducible, bounded evidence: 23 seeded properties
passed for selected functions, and one scheduler-driven test dynamically
reproduced a shared-state race. The historical Task 2 baseline remains
preserved but is not independently verified here. The results are
appropriately limited to the tested inputs, paths, and repositories.

## References

1. COMP 6710 Fall 2026 course materials and research task:
   [continuous-secsoft research assignment](https://github.com/paser-group/continuous-secsoft/tree/master/sqa-fall26/research).
2. fast-check race-condition tutorial:
   [Detect race conditions](https://fast-check.dev/docs/tutorials/detect-race-conditions/wrapping-up/).
3. fast-check documentation:
   [fast-check.dev](https://fast-check.dev/).
