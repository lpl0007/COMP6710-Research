# Task 3 Methodology

## Scope

The historical test scope contains three executed repositories:

1. Chakroun-Anas-turbo-console-log
2. sql-formatter-org-sql-formatter
3. VSCodeVim-Vim

The source inventory and CSV are repository/file-level evidence. A PASS is not
recorded unless a property test source exists for that function. The 582
`NOT_TESTED` rows are files not covered by completed tests; they are not failures.

## Test source and properties

Preserved test sources are in `task3/test-sources/`. Tests use fast-check
`numRuns: 100` in the historical source. Properties cover normalization,
counting, surrogate ranges, regex escaping, array helpers, and utility bounds.

These properties compare behavior to independent invariants. They do not merely
copy implementation statements. Shrinking is supplied by fast-check for failing
generated inputs.

## Reproducibility rules

- Pin fast-check to 3.23.2 for historical/VSCodeVim tests.
- Preserve the full test command, Node/npm version, seed, generated case count,
  exit code, duration, and log for every run.
- A seed may be supplied by fast-check’s `seed` assertion option or through
  framework-specific environment support.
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

The historical CSV reports 23 pass entries, 18 distinct passed function names,
and 2,300 claimed generated cases. This is a historical calculation from 23
x 100 source assertions; it is not a replacement for saved runner logs.
