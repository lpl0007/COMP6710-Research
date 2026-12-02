#!/usr/bin/env python3
"""Generate deterministic SHA-256 metadata for selected repository caches."""

import argparse
import csv
import hashlib
from pathlib import Path


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dataset-root", default="research-repos")
    parser.add_argument("--repository", nargs="+", required=True)
    parser.add_argument("--output", default="dataset/repository-sha256.csv")
    args = parser.parse_args()
    root = Path(args.dataset_root)
    rows = []
    for name in args.repository:
        repo = root / name
        if not repo.is_dir():
            rows.append({"Repository": name, "RelativePath": "", "Sha256": "", "Status": "MISSING"})
            continue
        for path in sorted(p for p in repo.rglob("*") if p.is_file()):
            rows.append({"Repository": name,
                         "RelativePath": path.relative_to(repo).as_posix(),
                         "Sha256": sha256(path),
                         "Status": "OK"})
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    with output.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=["Repository", "RelativePath", "Sha256", "Status"],
                                lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    print(f"Wrote {output}")


if __name__ == "__main__":
    main()
