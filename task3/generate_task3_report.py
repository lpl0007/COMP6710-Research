"""Deprecated: the former generator assigned Passed without executing tests."""

import sys


def main() -> int:
    print(
        "Report generation is disabled: use the committed task3-results.csv "
        "and its execution evidence. This script no longer overwrites results.",
        file=sys.stderr,
    )
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
