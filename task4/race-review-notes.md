# Task 4 — Race-condition review

## Method

The review was guided by the fast-check race-condition tutorial:
https://fast-check.dev/docs/tutorials/detect-race-conditions/wrapping-up/

The tutorial demonstrates using fast-check asynchronous scheduling to vary the order in which promises are released. The relevant API is available in the VSCodeVim copy of fast-check@3.23.2: scheduler(), scheduleFunction(), and waitAll().

The three Task 2 repositories were screened for asynchronous operations and shared mutable state. Candidate code paths were inspected for state changes surrounding asynchronous operations. Scheduler-driven testing was used to investigate overlapping operations in VSCodeVim's jump-history implementation.

## Findings

### Chakroun-Anas-turbo-console-log

Reviewed these asynchronous command handlers:
- src/commands/commentAllLogMessages.ts
- src/commands/deleteAllLogMessages.ts
- src/commands/uncommentAllLogMessages.ts
- src/commands/correctAllLogMessages.ts

These handlers read editor or document state and initiate edits. Several call editor.edit() without awaiting its returned promise. Concurrent invocations could be worth investigating because edits may be based on document state read before earlier edits complete. This is a potential concern only. No incorrect interleaving was reproduced, so the CSV records N.

### sql-formatter-org-sql-formatter

A search of production src for async, await, Promise, setTimeout, and setInterval did not identify an obvious asynchronous candidate. This was a limited source scan, not proof that the repository is free of race conditions. The reviewed source scope is recorded as src/ in the CSV.

### VSCodeVim-Vim

A confirmed race condition was reproduced in src/jumps/jumpTracker.ts.

Relevant production code:
- Line 28: isJumpingThroughHistory is a single shared boolean.
- Lines 95–99: handleFileJump checks the flag and resets it to false when a navigation event occurs.
- Lines 111–118: performFileJump sets the flag to true and awaits the VS Code document-opening operation.

The problem occurs when multiple history navigations overlap. Each navigation sets the same boolean to true. When the first navigation event is handled, it resets the flag to false. A second navigation event can then arrive while another history navigation is still pending. Because the flag is now false, handleFileJump incorrectly records that event as a new jump.

A scheduler-driven test was added to test/jumpTracker.test.ts:
- Test name: Reproduces overlapping history navigation race
- Uses fast-check's scheduler() and scheduleFunction().
- Stubs vscode.window.showTextDocument() to control the completion order.
- Calls the actual JumpTracker.performFileJump() method for two overlapping history navigations.
- Verifies that an unexpected jump-history entry is recorded.

The initial failing run produced a counterexample in which the file3 navigation event completed before the file2 event. The first event cleared the shared flag, and the second event was incorrectly recorded. The test was then changed to assert the reproduced behavior, and the isolated test passed after rebuilding the test output.

Verification command:

MOCHA_GREP="Reproduces overlapping history navigation race" xvfb-run -a yarn test

The test build and isolated test both completed successfully. This confirms a reproducible race in the reviewed implementation; it does not mean the production defect has been fixed.

Also reviewed src/util/externalCommand.ts. Its run() method updates previousExternalCommand before awaiting command execution. Overlapping calls could affect later command expansion, but the intended semantics and a concrete incorrect outcome were not established. This remains unconfirmed.

## Result and limitations

One race condition was dynamically confirmed in VSCodeVim-Vim/src/jumps/jumpTracker.ts. The other reviewed paths did not produce a confirmed race during this investigation. Found=N means that no race was confirmed by the review performed; it does not establish that the code is race-free.

The review was limited to the three selected repositories and the source paths and search patterns described above. The scheduler test demonstrates an incorrect interleaving in the actual JumpTracker implementation using controlled asynchronous document-opening behavior. The production implementation was not modified as part of this investigation.

## Deadline verification

On 2026-12-02 UTC, the test was rebuilt and rerun with fast-check 3.23.2.
The committed test source configures seed `6710` and 100 generated scheduler
cases; the count is source-derived and not printed in the log. The focused VS
Code extension host run passed the race reproduction and four utility
properties. The test
passed because its assertion expects the unexpected history entry; it is
dynamic evidence of the bug, not a fix. The final run produced no new failing
counterexample. See [`EXECUTION_EVIDENCE.md`](EXECUTION_EVIDENCE.md) for the
command and retained output.

The earlier exploration notes above mention an initial failing run and
counterexample. Its raw output was not retained with this submission; that
historical observation is separate from the reproducible seeded run recorded
here.