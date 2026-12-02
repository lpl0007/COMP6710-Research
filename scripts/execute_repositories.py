#!/usr/bin/env python3
"""Safely execute selected repository install/build/test commands with evidence."""

import argparse
import csv
import json
import subprocess
import time
from pathlib import Path


def run(command: list[str], cwd: Path, timeout: int, log: Path) -> tuple[int, float]:
    start = time.monotonic()
    try:
        with log.open("wb") as out:
            result = subprocess.run(command, cwd=cwd, stdout=out, stderr=subprocess.STDOUT,
                                    text=False, timeout=timeout)
        code = result.returncode
    except subprocess.TimeoutExpired:
        code = 124
    return code, time.monotonic() - start


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dataset-root", default="research-repos")
    parser.add_argument("--repositories", nargs="+",
                        default=["Chakroun-Anas-turbo-console-log",
                                 "sql-formatter-org-sql-formatter", "VSCodeVim-Vim"])
    parser.add_argument("--timeout", type=int, default=600)
    parser.add_argument("--output", default="task2/Task2-Execution-Evidence.csv")
    args = parser.parse_args()
    root = Path(args.dataset_root).resolve()
    evidence_dir = root.parent / "logs" / "task2"
    evidence_dir.mkdir(parents=True, exist_ok=True)
    rows = []
    for name in args.repositories:
        repo = root / name
        if not repo.is_dir():
            rows.append({"Repository": name, "Stage": "BLOCKED", "ExitCode": "",
                         "DurationSeconds": "", "Command": "", "Log": "",
                         "Classification": "MISSING_LOCAL_CACHE"})
            continue
        package = repo / "package.json"
        if not package.is_file():
            rows.append({"Repository": name, "Stage": "BLOCKED", "ExitCode": "",
                         "DurationSeconds": "", "Command": "", "Log": "",
                         "Classification": "NO_PACKAGE_JSON"})
            continue
        data = json.loads(package.read_text(encoding="utf-8"))
        lock = "yarn.lock" if (repo / "yarn.lock").is_file() else \
               "package-lock.json" if (repo / "package-lock.json").is_file() else None
        manager = "yarn" if lock == "yarn.lock" else "npm"
        install = [manager, "install"] + (["--frozen-lockfile"] if manager == "yarn" else
                                          ["--ci"] if lock == "package-lock.json" else [])
        scripts = data.get("scripts", {})
        stages = [("INSTALL", install)]
        if "build" in scripts:
            stages.append(("BUILD", [manager, "run", "build"]))
        if "test" in scripts:
            stages.append(("TEST", [manager, "test", "--", "--runInBand"]))
        for stage, command in stages:
            log = evidence_dir / f"{name}-{stage.lower()}.log"
            code, duration = run(command, repo, args.timeout, log)
            classification = "PASS" if code == 0 else ("TIMEOUT" if code == 124 else "FAIL")
            rows.append({"Repository": name, "Stage": stage, "ExitCode": code,
                         "DurationSeconds": f"{duration:.3f}", "Command": " ".join(command),
                         "Log": str(log.relative_to(root.parent)), "Classification": classification})
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    fields = ["Repository", "Stage", "ExitCode", "DurationSeconds", "Command", "Log", "Classification"]
    with output.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fields, lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    print(f"Wrote {output}")


if __name__ == "__main__":
    main()
