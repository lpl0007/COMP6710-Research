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
- `task3/task3-results.csv`: 605 rows, 23 `Passed`, 582 `NOT_TESTED`, and 18
  distinct passed function names.
- `task3/function-inventory.csv`: 4,394 unique implementation inventory records.
- `task4/race-results.csv`: seven reviewed source entries, of which one is `Y`.
- Three local repository checkouts exist: Turbo Console Log, SQL Formatter, and
  VSCodeVim.

## Prioritized deficiencies

| Priority | Deficiency | Affected evidence | Required change |
|---|---|---|---|
| Critical | Inventory methodology is not represented by a reusable script and existing CSV percentages cannot be independently reproduced from a clean machine | `Task2-Inventory.csv`, README | Added `scripts/inventory_repositories.py` with explicit filtering and metric |
| Critical | README claimed the original dataset was locally extracted, but this workspace has only three selected checkouts | README, dataset README | Remote dataset architecture and honest limitations added |
| Critical | Task 3 CSV records 605 file rows, not 605 tested functions; PASS entries are not accompanied by execution logs or seeds | Task 3 CSV and README | Keep official CSV schema, document that rows are file-level evidence, add seed/results methodology |
| Critical | Existing Task 3 generator fabricates “Passed” rows from an in-memory TESTED map rather than executing tests | `generate_task3_report.py` | Preserve historical evidence but do not present as generated test execution; add a runner/validation design |
| High | Existing Task 4 race claim has no saved counterexample, seed, scheduler artifact, or command log | Task 4 README/patch | Document prerequisites and missing evidence; require a seed and log before upgrading status |
| High | Candidate Race CSV includes test and generated directories and 3,854 matches | `race-candidates.csv` | Production-source filtering and manual prioritization required |
| High | No root setup or CI pipeline existed | Repository root | Added pinned Node manifest and GitHub Actions workflow |
| High | No CSV validator existed | All CSV files | Added `scripts/validate_csv.py` |
| Medium | Package manager and Node requirements are incompletely or inconsistently populated | Task2 Package Details | Execution script records actual stage outcomes; full remote run remains external |
| Medium | Existing test repository checkouts contain generated, dependency, and `.vscode-test` data | `research-repos/` | Exclude generated/dependency content in all audit scripts |
| Medium | Existing documentation has no academic report, requirements matrix, or final validation | docs | Added these documents |
| Medium | No remote inventory, transfer, resumable transfer, or SHA-256 workflow existed | Repository | Added PowerShell and SHA-256 scripts |

## Incorrect or unsupported claims

- `README.md` previously described 605 data rows inconsistently with the official
  header and did not distinguish one CSV entry from one executed case. Historical
  PASS rows now remain evidence only where corresponding test source exists.
- “Successfully tested” should mean installation/build/test stages all passed.
  Existing Task 2 evidence does not include a machine-readable execution log for
  every repository; therefore the three named executions remain documented
  evidence, not a basis for adding more claimed success.
- The Task 4 patch is a scheduler reproduction sketch, but the repository does not
  save a `fast-check` seed or initial counterexample log. It must not be described
  as fully reproducible until those artifacts are created.

## Dataset and methodology issues

The original archive is absent, so 430/285/273 cannot be independently recomputed
in this Codespace. Existing CSV values are accepted as historical local evidence
and labeled as such. Recomputed local-cache results are written separately by the
new inventory script and are not silently merged into historical counts.

Relevant files are defined by `.ts`, `.tsx`, `.mts`, and `.cts`, excluding hidden
files, `node_modules`, `.git`, generated build/output directories, lockfiles,
coverage data, `.vscode-test`, and `.d.ts` declaration files. The percentage is
TypeScript-related-file count divided by all relevant source-like files in this
policy, not divided by every byte or all files in a repository.

## Deadline follow-up — 2026-12-02

- Task 3 properties were rerun with fast-check seed `6710` and 100 runs per
  property. The 23 passing CSV entries now match the executed test names, and
  console logs are retained under `task3/execution-logs/`.
- The legacy Task 3 generator is disabled because it marked static test
  definitions `Passed` without running them and would overwrite the result
  CSV.
- The Task 4 scheduler test was rebuilt and passed as a reproduction test:
  its expected assertion observes the unexpected history entry. The final
  run used seed `6710` and 100 scheduler cases. The production race remains
  unfixed; six `N` results mean only that no race was confirmed in those
  reviewed paths.
- The full repository test-suite counts in `RUNNABLE.md` are preserved as
  previously recorded evidence, but their raw logs were not retained and
  those suites were not rerun during this deadline verification.
- Windows PowerShell 5.1 execution, the local dataset audit, and independent
  recomputation of the historical 430/285 inventory remain outstanding.
