# Task 4: Race-Condition Analysis

## Overview

This task investigates potential race-condition vulnerabilities in the
TypeScript repositories selected during Task 2.

The analysis uses the fast-check scheduler tutorial as methodological
guidance. The scheduler can control the ordering of asynchronous
operations, helping expose unexpected interleavings.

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
asynchronous operations. Potential concurrency concerns were documented
in `race-review-notes.md`.

The results are recorded in `race-results.csv` using the required columns:

`FilePath,Found,Location,ObservedConsequence`

No race condition was dynamically confirmed during this investigation.
The static review and candidate scanner cannot prove that the code is
free of race conditions.

## Limitations

The scanner uses pattern matching rather than control-flow or data-flow
analysis. It may identify harmless asynchronous operations and may miss
concurrency issues that do not match its patterns.

Although the fast-check scheduler API was examined, a scheduler-driven
test against the selected production code was not completed. Therefore,
the results should be interpreted as preliminary analysis rather than
proof of the presence or absence of race-condition vulnerabilities.