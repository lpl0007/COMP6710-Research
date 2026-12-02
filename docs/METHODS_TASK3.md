# Task 3 Methodology

## Scope

The focused test scope contains three selected repositories:

1. Chakroun-Anas-turbo-console-log
2. sql-formatter-org-sql-formatter
3. VSCodeVim-Vim

The source inventory and CSV are repository/file-level evidence. A PASS is not
recorded unless a property test source exists for that function. The 582
`NOT_TESTED` rows are files not covered by completed tests; they are not failures.

## Test source and properties

Preserved test sources are in `task3/test-sources/`. Tests use fast-check
`numRuns: 100` in the committed source. Properties cover normalization,
counting, surrogate ranges, regex escaping, array helpers, and utility bounds.

These properties compare behavior to independent invariants. They do not merely
copy implementation statements. Shrinking is supplied by fast-check for failing
generated inputs. The committed sources configure seed `6710` and 100 runs per property.
The committed logs report 4 Turbo Console Log, 15 SQL Formatter, and 4
VSCodeVim property tests passing. The source snapshots and the `expandPhrases`
patch contain 23 property tests across 18 function names; the 582 `NOT_TESTED`
rows remain uncovered.

## Reproducibility rules

- The committed test sources pin the seed and run count. The logs capture
  runner output and aggregate pass counts, but do not print the seed, generated
  case total, or a shell exit-code line.
- The source-repository versions recorded in the evidence are fast-check 2.25.0
  for Turbo Console Log and SQL Formatter and 3.23.2 for VSCodeVim. The nested
  source repositories and their lockfiles are not included in this repository.
- The 2,300 generated cases are calculated from 23 executed properties at 100
  runs each; the total is not printed by the runners.
- Capture the smallest shrunk counterexample for FAIL results.
- Do not count a property as PASS until the test process has executed and exited
  zero.

## Counting conventions

- `Function coverage`: distinct function names that execute at least one passing
  or failing property test.
- `Property coverage`: distinct test cases executed.
- `Line coverage`: separate coverage tooling output, not inferred from function
  coverage.
- `Generated cases`: sum of fast-check assertion `numRuns` values actually run.

The CSV reports 23 passing property cases, 18 distinct function names, and
2,300 generated cases derived from the committed source settings and test
counts. The logs corroborate successful runner results, but do not independently
record fast-check seeds or generated-case totals.

The course specification lists `Passed` and `Failed` as the Task 3 status
values. This CSV also uses `NOT_TESTED` for uncovered files. This is an
intentional extension to distinguish untested files from failures, but it is
not one of the specified status values.
