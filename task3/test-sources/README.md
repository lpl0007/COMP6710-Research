# Task 3 Property-Test Sources

This directory preserves the property-based test source files added to the three repositories used for Task 3.

These files are source snapshots. They are not standalone test projects and must be restored to their corresponding repository checkouts before execution.

## Source file locations

| Preserved file | Original repository path |
|---|---|
| `turbo-console-log-bracket-count.property.test.ts` | `Chakroun-Anas-turbo-console-log/src/test/unit/property/bracket-count.property.test.ts` |
| `turbo-console-log-closing-element-line.property.test.ts` | `Chakroun-Anas-turbo-console-log/src/test/unit/property/closing-element-line.property.test.ts` |
| `sql-formatter-regexAndPosition.property.test.ts` | `sql-formatter-org-sql-formatter/test/unit/regexAndPosition.property.test.ts` |
| `sql-formatter-utils.property.test.ts` | `sql-formatter-org-sql-formatter/test/unit/utils.property.test.ts` |
| `vscodevim-fastCheck.property.test.ts` | `VSCodeVim-Vim/test/util/fastCheck.property.test.ts` |

The additional `expandPhrases` test is preserved as `../sql-formatter-expandPhrases-property-test.patch`.

## Restoring the tests

From the main project root, after checking out the three repositories under `research-repos/`, run:

```bash
cp task3/test-sources/turbo-console-log-bracket-count.property.test.ts research-repos/Chakroun-Anas-turbo-console-log/src/test/unit/property/bracket-count.property.test.ts
cp task3/test-sources/turbo-console-log-closing-element-line.property.test.ts research-repos/Chakroun-Anas-turbo-console-log/src/test/unit/property/closing-element-line.property.test.ts
cp task3/test-sources/sql-formatter-regexAndPosition.property.test.ts research-repos/sql-formatter-org-sql-formatter/test/unit/regexAndPosition.property.test.ts
cp task3/test-sources/sql-formatter-utils.property.test.ts research-repos/sql-formatter-org-sql-formatter/test/unit/utils.property.test.ts
cp task3/test-sources/vscodevim-fastCheck.property.test.ts research-repos/VSCodeVim-Vim/test/util/fastCheck.property.test.ts
git apply ../../task3/sql-formatter-expandPhrases-property-test.patch
Install each repository's dependencies and use its existing test instructions to execute the tests.
