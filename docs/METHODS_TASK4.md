# Task 4 Methodology

## Candidate discovery

`task4/analyze_race_candidates.py` searches implementation TypeScript for async
functions, await expressions, promises, timers, event registration/removal, and
shared `this` state assignments. Matches are candidates, not findings.

## Manual prioritization

Candidates are prioritized by:

1. shared mutable state,
2. overlapping async operations,
3. realistic user/event timing,
4. a clear incorrect observable outcome,
5. feasibility of a small scheduler reproduction.

## Scheduler reproduction

The committed VSCodeVim reproduction patches `showTextDocument` and schedules
completion of two overlapping calls. It invokes the production
`JumpTracker.performFileJump` method and checks for the unexpected history
entry after the shared suppression flag is cleared. Scheduler-driven testing
explores controlled promise release order rather than wall-clock timing alone.

Every dynamic reproduction must save:

- production repository commit,
- test patch,
- fast-check seed and counterexample,
- command and exit code,
- observed outcome,
- a distinction among confirmed, potential, and no-race outcomes.

## Current evidence status

The committed test patch targets VSCodeVim/Vim commit
`2805fb4dc454f83fa085232212e3b8697c25dbb9`. The committed log records the race
test passing. Seed `6710` and 100 scheduler runs are configured in the test
source, not printed in the log. The passing assertion expects the unexpected
history entry, so it is evidence of reproducing the defect, not evidence of a
fix. No new failing counterexample was emitted in the successful run; an
earlier counterexample mentioned in notes has no retained raw log.

The other six CSV entries are paths where this investigation did not confirm
a race. They are not proofs of race freedom. The manual review and dynamic
test cover a limited set of paths in three repositories.
