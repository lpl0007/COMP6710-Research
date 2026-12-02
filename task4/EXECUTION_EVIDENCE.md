# Task 4 — Scheduler Execution Evidence

## Run details

On 2026-12-02 UTC, the VSCodeVim test output was rebuilt and the focused
extension-host tests were run in Codespaces Linux with Node.js v24.22.2,
Yarn 1.22.22, VS Code 1.148.0, and fast-check 3.23.2. The committed patch
configures seed `6710` and 100 scheduler runs; the run count is source-derived.

From the project root:

```bash
cd research-repos/VSCodeVim-Vim
yarn build-test
MOCHA_GREP='fast-check utility properties|Reproduces overlapping history navigation race' xvfb-run -a yarn test
```

The build succeeded and the focused run exited 0 with 5 passing tests:
the race reproduction and four utility property tests. The retained full
console output is
[`vscodevim-property-race-seed6710-final.log`](../task3/execution-logs/vscodevim-property-race-seed6710-final.log).
The VS Code host emitted DBus and extension-host warnings, but they did not
cause test failures.

The log records the passing test and process output, but does not print the
fast-check seed or generated schedule count. Seed `6710` and 100 runs are
configured in the committed test patch; the schedule count is derived from
that configuration.

## Interpretation

The race test invokes the production `JumpTracker.performFileJump` method
while controlling overlapping document-opening completions. Its passing
assertion expects one unexpected jump-history entry. Therefore, the pass
means that the race behavior was dynamically reproduced; it does not mean
the production bug was corrected. The run did not emit a new failing
counterexample because the test is written to assert the observed defect.

`race-results.csv` retains one `Y` for the dynamically reproduced
JumpTracker race and six `N` entries for reviewed paths where a race was not
confirmed. `N` does not mean race-free. The review remains limited to the
documented code paths and three selected repositories.

The earlier review notes mention a prior failing run and counterexample;
its raw console log was not retained. The final reproducible run and its
limitations are recorded here.
