#!/usr/bin/env python3
"""Inventory local repository checkouts using the project-defined TypeScript metric."""

import argparse
import csv
import json
import os
import shutil
from pathlib import Path

TS_SUFFIXES = {".ts", ".tsx", ".mts", ".cts"}
EXCLUDED_DIR_NAMES = {
    ".git", ".hg", ".svn", "node_modules", "vendor", "dist", "build", "out",
    "coverage", ".coverage", ".vscode-test", ".idea",
}
GENERATED_NAMES = {"package-lock.json", "yarn.lock", "pnpm-lock.yaml"}


def is_relevant_file(path: Path) -> bool:
    if path.name.startswith(".") or path.name in GENERATED_NAMES:
        return False
    if path.name.endswith(".d.ts"):
        return False
    if any(part in EXCLUDED_DIR_NAMES for part in path.parts):
        return False
    return path.is_file()


def inspect_repository(repo: Path) -> dict:
    relevant = [p for p in repo.rglob("*") if is_relevant_file(p)]
    ts = [p for p in relevant if p.suffix.lower() in TS_SUFFIXES]
    package = repo / "package.json"
    package_data = {}
    if package.is_file():
        try:
            package_data = json.loads(package.read_text(encoding="utf-8"))
        except (json.JSONDecodeError, OSError):
            package_data = {}
    scripts = package_data.get("scripts", {}) if isinstance(package_data, dict) else {}
    lockfiles = [name for name in ("package-lock.json", "npm-shrinkwrap.json",
                                   "yarn.lock", "pnpm-lock.yaml") if (repo / name).is_file()]
    managers = []
    if (repo / "package-lock.json").is_file() or (repo / "npm-shrinkwrap.json").is_file():
        managers.append("npm")
    if (repo / "yarn.lock").is_file():
        managers.append("yarn")
    if (repo / "pnpm-lock.yaml").is_file():
        managers.append("pnpm")
    percent = (100 * len(ts) / len(relevant)) if relevant else 0.0
    return {
        "Repository": repo.name,
        "RemotePath": "",
        "TotalRelevantFiles": len(relevant),
        "TypeScriptFiles": len(ts),
        "TypeScriptPercent": f"{percent:.2f}",
        "Meets5Percent": "True" if percent >= 5.0 else "False",
        "HasPackageJson": "True" if package.is_file() else "False",
        "ScriptNames": ";".join(sorted(scripts)),
        "PackageManager": ";".join(managers),
        "Lockfiles": ";".join(lockfiles),
        "HasTsConfig": "True" if (repo / "tsconfig.json").is_file() else "False",
        "Sha256": "",
        "Status": "LOCAL_CACHE",
    }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dataset-root", default="research-repos")
    parser.add_argument("--manifest", default="dataset/dataset-manifest.csv")
    parser.add_argument("--inventory", default="task2/Task2-Inventory-Current.csv")
    args = parser.parse_args()

    root = Path(args.dataset_root).resolve()
    if not root.is_dir():
        raise SystemExit(
            f"Dataset cache not found: {root}\n"
            "This operation requires a local cache or remote dataset transfer; "
            "see README.md and scripts/Connect-Dataset.ps1."
        )

    rows = [inspect_repository(p) for p in sorted(root.iterdir()) if p.is_dir()]
    manifest = Path(args.manifest)
    inventory = Path(args.inventory)
    manifest.parent.mkdir(parents=True, exist_ok=True)
    inventory.parent.mkdir(parents=True, exist_ok=True)
    fields = list(rows[0]) if rows else [
        "Repository", "RemotePath", "TotalRelevantFiles", "TypeScriptFiles",
        "TypeScriptPercent", "Meets5Percent", "HasPackageJson", "ScriptNames",
        "PackageManager", "Lockfiles", "HasTsConfig", "Sha256", "Status",
    ]
    for output in (manifest, inventory):
        with output.open("w", newline="", encoding="utf-8") as f:
            writer = csv.DictWriter(f, fieldnames=fields, lineterminator="\n")
            writer.writeheader()
            writer.writerows(rows)

    print(f"Repositories scanned: {len(rows)}")
    print(f"TypeScript threshold: {sum(r['Meets5Percent']=='True' for r in rows)}")
    print(f"Wrote {manifest}")
    print(f"Wrote {inventory}")


if __name__ == "__main__":
    main()
