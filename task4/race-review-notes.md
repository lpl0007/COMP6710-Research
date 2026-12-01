# Task 4 — Race-condition review

## Method

The review was guided by the fast-check race-condition tutorial:
https://fast-check.dev/docs/tutorials/detect-race-conditions/wrapping-up/

The tutorial demonstrates using fast-check asynchronous scheduling to vary the order in which promises are released. The relevant API is available in the VSCodeVim copy of fast-check@3.23.2: scheduler(), scheduleFunction(), waitAll(), and report().

The three Task 2 repositories were screened for asynchronous operations and shared mutable state. Candidate code paths were inspected for state changes surrounding asynchronous operations. The CSV records reviewed paths and uses Found=N where no race was confirmed.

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

Reviewed src/jumps/jumpTracker.ts:
- _currentJumpNumber is shared mutable state, initialized at line 19.
- recordJumpBack changes the index at lines 205 and 207.
- recordJumpForward changes the index at line 228.
- jumpThroughHistory updates the history index before awaiting performFileJump, around lines 158–184.
- performFileJump sets isJumpingThroughHistory before awaiting VS Code document or file operations.
- handleFileJump checks and resets that flag around lines 96–97.

Overlapping navigation requests could be worth investigating because shared history state is modified before asynchronous file navigation completes. Existing tests exercise sequential behavior. The test tree did not provide an obvious mock or control point for showTextDocument() or existsAsync(), and no overlapping execution was reproduced against the actual implementation. The CSV therefore records N.

Also reviewed src/util/externalCommand.ts. Its run() method updates previousExternalCommand before awaiting command execution. Overlapping calls could affect later command expansion, but the intended semantics and a concrete incorrect outcome were not established. This remains unconfirmed.

## Result and limitations

No production race condition was dynamically confirmed in these three repositories during this review. Found=N means that no race was confirmed by the review performed; it does not establish that the code is race-free.

The fast-check scheduler API was inspected, but a scheduler-driven test against actual production code was not completed. A synthetic model would demonstrate only a possible interleaving in that model, not a defect in the repository, so no synthetic result is reported as a repository finding.

The review was limited to the three selected repositories and the source paths and search patterns described above. A stronger follow-up would introduce controlled dependencies or stubs around asynchronous editor and file-system operations, then use fc.scheduler() to explore overlapping calls and assert the expected history index and navigation state.
