# Requirements-to-Deliverables Matrix

“Available evidence” means committed files or actual local tools. Requirements
that need the 15 GB remote archive are marked incomplete in this environment and
must be run from Windows PowerShell.

| Requirement | Existing address | Status | Missing/remaining | Verification |
|---|---|---|---|---|
| Task 1 TypeScript familiarity | README | Complete (submission process) | No formal quiz or evidence expected in repository | README/project structure |
| Task 2 download/archive | dataset README | Blocked/implemented remote access | 15 GB archive unavailable here | Inspect remote host and transfer script |
| Task 2 >=5% TypeScript | Historical Task2 CSV | Complete historically; not independently rerun | Original archive absent | Reconcile with recomputed inventory |
| Task 2 RUNNABLE.md | RUNNABLE.md | Complete for historical results | No machine execution evidence for 273 candidates | CSV and logs |
| Task 3 official CSV schema | task3/task3-results.csv | Complete | 582 NOT_TESTED | CSV validator |
| Task 3 fast-check programs | committed test source snapshots | Complete for selected properties | Only three selected repositories and 18 functions are covered | Seeded test run and retained console logs |
| Task 3 target functions in each TS file | function inventory + NOT_TESTED rows | Partially complete | Function-by-function coverage | Compare inventory to Pass/NOT_TESTED |
| Task 3 requirements.txt | task3/requirements.txt | Present | Requirements are npm-style/needs pinning review | Clean setup and command |
| Task 3 README instructions | task3/README.md | Complete | No full dataset sweep | Seeded commands and execution evidence |
| Task 4 official CSV schema | task4/race-results.csv | Complete | Six paths were not confirmed as race-free | CSV validator |
| Task 4 fast-check scheduler | race patch | Dynamically reproduced | No new failing counterexample in final passing run; earlier raw log unavailable | Focused seeded test and retained output |
| Task 4 method README | task4/README.md | Complete | Review scope remains limited | Seed, command, interpretation, and log documented |
| Remote SSH configuration | Connect-Dataset.ps1 | Implemented | Windows execution requires user credentials/configuration | `-InventoryOnly` on Windows |
| Remote inventory | PowerShell script | Implemented | Remote host and archive unavailable | Remote JSONL manifest |
| Selective transfer | PowerShell `-Repository` | Implemented | User must supply repositories | Local cache SHA-256 |
| Resumable transfer | SCP with OpenSSH resume options | Partial | Full `rsync` semantics may require separate rsync binary | Transfer rerun succeeds |
| SHA-256 verification | sha256_dataset.py | Implemented | Remote-side checksum and transfer verification automation | Repository SHA CSV |
| Local cache | research-repos plus .gitignore | Implemented | Remote cache populate in Windows environment | Inventory script |
| Remote execution | Execution script | Implemented | Run against real local cache | Task2 Execution Evidence |
| Reproducible setup | package.json, scripts | Implemented | Full dependency install must be run | npm ci/test |
| CI | GitHub workflow | Implemented | Dataset-dependent steps remain manual | GitHub Actions |
| Academic report | docs/RESEARCH_REPORT.md | Implemented | Refresh after new actual runs | Cross-check numbers |
| Final audit | docs/FINAL_VALIDATION.md | Implemented | Remote results remain manual | Commands/results |
