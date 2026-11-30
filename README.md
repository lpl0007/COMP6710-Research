# COMP 6710 Research Project

This repository contains the work for the COMP 6710 research project on testing TypeScript-based Visual Studio Code extensions.

## Project workflow

1. **TypeScript familiarization** — review the TypeScript language and tooling.
2. **Repository identification and execution** — inspect the provided VS Code extension dataset, identify repositories with at least 5% TypeScript-related files, and determine which repositories are runnable.
3. **Automated testing with fast-check** — develop and run property-based tests for TypeScript files/functions in the runnable repositories.
4. **Race-condition detection** — develop and apply a methodology for detecting race conditions.

## Repository structure

```text
COMP6710-Research/
├── dataset/          # Dataset location/instructions (check redistribution permissions first)
├── task2/            # Repository identification and execution scripts/results
├── task3/            # fast-check testing programs, instructions, and CSV results
├── task4/            # Race-condition detection programs, instructions, and CSV results
├── docs/             # Research notes and methodology
├── RUNNABLE.md       # List of repositories that successfully run
└── README.md
```

## Dataset

The assignment references an archive named `yzz0229-VSCODE-DATA.zip`. Access to the archive is currently unresolved. The dataset will be added or referenced here once access and any redistribution restrictions are clarified.

## Status

- [ ] Review TypeScript basics
- [ ] Obtain the provided dataset
- [ ] Identify repositories meeting the 5% TypeScript-related-file threshold
- [ ] Determine which repositories are runnable
- [ ] Implement fast-check testing and generate the Task 3 CSV
- [ ] Implement race-condition detection and generate the Task 4 CSV
- [ ] Complete documentation and verify deliverables
