# Project Audit

## Audit scope and evidence

This audit covers all tracked project files plus the existing extracted repository
copies. The 15 GB archive is not in the workspace, and no remote SSH connection is
available in the audited environment. Counts below are therefore reconciled only
against committed CSV and source evidence.

## What was verified

- `task2/Task2-Inventory.csv`: 430 unique repositories and 285 repositories marked
  meeting the 5% threshold.
- `task2/Task2-Executable-Check.csv`: 285 unique qualifying repositories.
- Of those rows, 275 have a package.json and 273 have at least one npm script.
- `task3/task3-results.csv`: 23 tested property rows, all `Passed`; the
  separate coverage manifest contains 582 `NOT_TESTED` files. The archived
  combined CSV preserves the prior 605 rows; 18 functions have passing tests.
- `task3/function-inventory.csv`: 4,394 unique implementation inventory records.
- `task4/race-results.csv`: seven reviewed source entries, of which one is `Y`.
- Three local repository checkouts exist: Turbo Console Log, SQL Formatter, and
  VSCodeVim.

## Prioritized deficiencies

| Priority | Deficiency | Affected evidence | Required change |
|---|---|---|---|
| Critical | Inventory methodology is not represented by a reusable script and existing CSV percentages cannot be independently reproduced from a clean machine | `Task2-Inventory.csv`, README | Added `scripts/inventory_repositories.py` with explicit filtering and metric |
| Critical | README claimed the original dataset was locally extracted, but this workspace has only three selected checkouts | README, dataset README | Remote dataset architecture and honest limitations added |
| Critical | Only 23 of 605 source records have executed property results | Task 3 result CSV, coverage manifest, archive, sources, and logs | Addressed: keep executed cases in the official-schema result file and preserve untested files separately |
| Critical | Existing Task 3 generator can mark static test definitions `Passed` without executing them and can overwrite the result CSV | `generate_task3_report.py` | Keep disabled and do not use as execution evidence |
| High | Task 4 race reproduction is backed by a passing scheduler test and committed log, but the log does not print the seed/schedule count or preserve a generated counterexample | Task 4 README/patch/log | Describe as a bounded reproduction, not a fix or exhaustive race search |
| High | Candidate Race CSV includes test and generated directories and 3,854 matches | `race-candidates.csv` | Production-source filtering and manual prioritization required |
| High | No root setup or CI pipeline existed | Repository root | Added pinned Node manifest and GitHub Actions workflow |
| High | No CSV validator existed | All CSV files | Added `scripts/validate_csv.py` |
| Medium | Package manager and Node requirements are incompletely or inconsistently populated | Task2 Package Details | Execution script records actual stage outcomes; full remote run remains external |
| Medium | Existing test repository checkouts contain generated, dependency, and `.vscode-test` data | `research-repos/` | Exclude generated/dependency content in all audit scripts |
| Medium | Documentation includes an academic report and requirements matrix, but no `docs/FINAL_VALIDATION.md`; some audit and matrix statements were stale | docs | Keep the current limitations explicit and avoid references to missing files |
| Medium | No remote inventory, transfer, resumable transfer, or SHA-256 workflow existed | Repository | Added PowerShell and SHA-256 scripts |

## Incorrect or unsupported claims

- `README.md` previously described 605 data rows inconsistently with the official
  header and did not distinguish one CSV entry from one executed case. Historical
  PASS rows now remain evidence only where corresponding test source exists.
- “Successfully tested” should mean installation/build/test stages all passed.
  The committed logs cover focused property tests and a race reproduction in
  selected checkouts, not the full-suite counts retained in `RUNNABLE.md`.
- The Task 4 test invokes production `JumpTracker.performFileJump` behavior and
  asserts the unexpected history entry. It reproduces the reported race in the
  committed test, but does not fix it or establish that all races were found.
  The test source configures seed `6710` and 100 scheduler runs; the log does not
  print those settings or a generated counterexample.

## Dataset and methodology issues

The original dataset is on the user's Windows machine and is not accessible from
this Codespace. Therefore 430/285/273 cannot be independently recomputed here.
Existing CSV values are accepted as historical evidence and labeled as such.
Recomputed local-cache results are written separately by the inventory script
and are not silently merged into historical counts.

Relevant files are defined by `.ts`, `.tsx`, `.mts`, and `.cts`, excluding hidden
files, `node_modules`, `.git`, generated build/output directories, lockfiles,
coverage data, `.vscode-test`, and `.d.ts` declaration files. The percentage is
TypeScript-related-file count divided by all relevant source-like files in this
policy, not divided by every byte or all files in a repository.

## Deadline follow-up — 2026-12-02

- Task 3 sources configure fast-check seed `6710` and 100 runs per property.
  Logs corroborate passing test totals, while generated-case totals are
  source-derived. The 23 passing CSV entries now match the executed test names, and
  console logs are retained under `task3/execution-logs/`. The official result
  CSV contains only `Passed`/`Failed`; 582 untested files are in the coverage
  manifest and the prior combined CSV is archived.
- The legacy Task 3 generator is disabled because it marked static test
  definitions `Passed` without running them and would overwrite the result
  CSV.
- The Task 4 scheduler test was rebuilt and passed as a reproduction test:
  its expected assertion observes the unexpected history entry. The final
  source configures seed `6710` and 100 scheduler cases; the count is
  source-derived. The production race remains
  unfixed; six `N` results mean only that no race was confirmed in those
  reviewed paths.
- The full repository test-suite counts in `RUNNABLE.md` are preserved as
  earlier claims, but their raw logs were not retained and those suites were
  not rerun during this deadline verification. The committed logs support
  focused tests only.
- Windows PowerShell 5.1 execution, the local dataset audit, and independent
  recomputation of the historical 430/285 inventory remain outstanding.
