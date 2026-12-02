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

The existing VSCodeVim reproduction patches `showTextDocument` and schedules
completion of two overlapping calls. Scheduler-driven testing explores controlled
promise release order rather than Wall-clock timing alone.

Every dynamic reproduction must save:

- production repository commit,
- test patch,
- fast-check seed and counterexample,
- command and exit code,
- observed outcome,
- a distinction among confirmed, potential, and no-race outcomes.

## Current evidence status

One production-code race is documented for `jumpTracker.ts`, but its patch is not
accompanied by a saved seed or output log in the repository. It is therefore
retained as a reported reproduction claim requiring final log capture. The other
six entries are unconfirmed results, not proofs of race freedom.
