# Task 4: Race-Condition Analysis

## Overview

This task investigates potential race-condition vulnerabilities in the
TypeScript repositories selected during Task 2.

The analysis uses the fast-check scheduler tutorial as methodological
guidance. The scheduler controls the ordering of asynchronous operations,
helping expose unexpected interleavings.

## Automated Candidate Scanner

The program `analyze_race_candidates.py` scans TypeScript implementation
files in the selected repositories for concurrency-related patterns,
including:

- Async functions and await expressions
- Promise usage and chained callbacks
- Timers and scheduled callbacks
- Event registration and removal
- Assignments to object instance state

Run the scanner from the project root:

    python3 task4/analyze_race_candidates.py

The program generates `race-candidates.csv`, which records the repository,
file path, line number, detected pattern, and matching source line.

These matches are candidates for manual review. They do not establish
that a race condition exists.

## Manual Review and Results

The selected source files were reviewed for shared mutable state and
asynchronous operations. Potential concurrency concerns and test evidence
are documented in `race-review-notes.md`.

The results are recorded in `race-results.csv` using the required columns:

`FilePath,Found,Location,ObservedConsequence`

One race condition was dynamically reproduced in
`VSCodeVim-Vim/src/jumps/jumpTracker.ts`.

The defect involves the shared `isJumpingThroughHistory` boolean. When
multiple history navigations overlap, one navigation event can reset the
flag while another navigation is still pending. The later event can then
be incorrectly recorded as a new jump.

A scheduler-driven test was added to
`VSCodeVim-Vim/test/jumpTracker.test.ts` using fast-check 3.23.2. It
controls the completion order of document-opening operations and invokes
the actual JumpTracker navigation method.

The committed test patch configures seed `6710` and 100 scheduler runs; the
count is source-derived, not printed in the log. The successful focused run
and its retained console output are documented in
[`EXECUTION_EVIDENCE.md`](EXECUTION_EVIDENCE.md). A passing test means the
test reproduced the unexpected history entry asserted by the test; it does
not mean the production defect was fixed.

To run the focused test from the VSCodeVim-Vim repository directory:

    yarn build-test
    MOCHA_GREP="Reproduces overlapping history navigation race" xvfb-run -a yarn test

The test verifies that the unexpected history entry is reproduced. The
production code was not modified to fix the defect.

## Limitations

The scanner uses pattern matching rather than control-flow or data-flow
analysis. It may identify harmless asynchronous operations and may miss
concurrency issues that do not match its patterns.

The manual review covered selected source paths in three repositories,
not every possible execution path. A result of `Found=N` means that no
race was confirmed in the reviewed path; it does not prove that the path
or repository is free of race conditions.

The scheduler test demonstrates a reproducible interleaving in the
reviewed JumpTracker implementation. The final seeded run did not produce
a new failing counterexample because the test is written to assert the
observed defect. It does not establish the prevalence or impact of the
issue in all real-world usage scenarios.

## Scheduler Test Source

The file `jumpTracker-scheduler-test.patch` contains the fast-check scheduler test used to reproduce the race condition in `VSCodeVim-Vim`.

The patch was created against VSCodeVim/Vim commit:

`2805fb4dc454f83fa085232212e3b8697c25dbb9`

To reproduce the test:

1. Check out the commit above in a local copy of VSCodeVim/Vim.
2. Apply the patch from the root of that repository:

   ```bash
   git apply /path/to/jumpTracker-scheduler-test.patch
   ```
3. Install dependencies and run the focused test:

   ```bash
   yarn install --frozen-lockfile
   yarn build-test
   MOCHA_GREP="Reproduces overlapping history navigation race" xvfb-run -a yarn test
   ```

Run these commands from the VSCodeVim-Vim repository root.