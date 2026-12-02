# Windows Dataset Discovery and Integrity Audit

This workflow inspects the original dataset from Windows PowerShell 5.1. It is
read-only with respect to the input dataset. All generated files go to a
separate output directory. It does not assume the dataset contains a fixed
number of repositories or a particular archive/folder structure.

## What is included

- `scripts/windows/Discover-Dataset.ps1` recursively classifies accessible
  files and directories, identifies package manifests, TypeScript extensions,
  archive formats, large files, dependency/build directories, and likely Git
  repository markers.
- `scripts/windows/New-DatasetManifest.ps1` computes SHA-256 in a streaming
  file read. By default it omits `.git`, dependency, generated, and build
  directories. Pass `-IncludeGeneratedDirectories` to include those paths.
  `-Resume` reuses a prior verified hash only when the canonical dataset root,
  relative path, length, and UTC last-write timestamp all match.
- `scripts/windows/Compare-DatasetInventory.ps1` compares the historical CSV,
  the independently produced current inventory, and discovered candidate
  directories. It does not infer that a package is runnable.
- `scripts/windows/Test-DatasetScripts.ps1` makes a temporary fixture and
  exercises discovery, duplicate basenames, output separation, large-file
  hashing, exclusions, resume, and preservation of a prior manifest on an
  explicitly failed run.

All scripts target Windows PowerShell 5.1. The input root itself may not be a
directory junction or symbolic link. Directory reparse points encountered
below it are recorded and not traversed. File reparse points are recorded but
not opened or dereferenced.

## Run from the repository root in Windows PowerShell 5.1

First inspect the legacy script and CSV without changing them:

```powershell
Get-Content -LiteralPath 'C:\Users\lanie\Documents\Task2-Inventory.ps1'
Import-Csv -LiteralPath 'C:\Users\lanie\Documents\Task2-Inventory.csv' |
    Measure-Object
```

Run the local fixture checks before examining the original data:

```powershell
.\scripts\windows\Test-DatasetScripts.ps1
```

Discover the dataset:

```powershell
$datasetRoot = 'C:\yzz0229-VSCODE-DATA'
$results = 'C:\Users\lanie\Documents\COMP6710-Research-results'
.\scripts\windows\Discover-Dataset.ps1 `
    -DatasetRoot $datasetRoot `
    -OutputDirectory $results `
    -LargeFileThresholdMB 100
```

Review the summary, errors, classifications, and log before hashing:

```powershell
Get-Content -LiteralPath (Join-Path $results 'dataset-summary.json') -Raw
Import-Csv -LiteralPath (Join-Path $results 'dataset-errors.csv')
Import-Csv -LiteralPath (Join-Path $results 'dataset-discovery.csv') |
    Group-Object Classification | Sort-Object Name |
    Select-Object Name, Count
```

Create the initial manifest after reviewing which directories will be excluded:

```powershell
.\scripts\windows\New-DatasetManifest.ps1 `
    -DatasetRoot $datasetRoot `
    -OutputDirectory $results
```

Resume later without rehashing files whose root, relative path, size, and
last-write time match a prior successful row:

```powershell
.\scripts\windows\New-DatasetManifest.ps1 `
    -DatasetRoot $datasetRoot `
    -OutputDirectory $results `
    -Resume
```

To hash dependencies and generated output as well, use
`-IncludeGeneratedDirectories`. This may greatly increase runtime and result
size.

## Reconcile Task 2 after independently generating a current inventory

The comparison requires:

1. The untouched historical Task 2 CSV.
2. A separate current inventory CSV generated using the chosen and documented
   TypeScript denominator/filtering methodology.
3. This workflow's `dataset-discovery.csv`.

The comparison script accepts a current inventory with a `Repository` column
and either a `Meets5Percent`/`MeetsThreshold`/`Qualifies` column or a
`TypeScriptPercent` column. It accepts a discovery CSV with
`RepositoryCandidate` and `RelativePath` columns.

Only after discovery confirms that immediate child directories are repository
roots, and after reviewing the legacy script's denominator/exclusion rules, a
separately named current inventory can be generated with the existing Python
inventory helper:

```powershell
python .\scripts\inventory_repositories.py `
    --dataset-root $datasetRoot `
    --manifest (Join-Path $results 'current-dataset-manifest.csv') `
    --inventory (Join-Path $results 'Task2-Inventory-Current.csv')
```

That helper's methodology is not assumed to match the historical PowerShell
script. Document and compare the differences before interpreting qualification
changes.

```powershell
.\scripts\windows\Compare-DatasetInventory.ps1 `
    -HistoricalCsv 'C:\Users\lanie\Documents\Task2-Inventory.csv' `
    -CurrentInventoryCsv (Join-Path $results 'Task2-Inventory-Current.csv') `
    -DiscoveryCsv (Join-Path $results 'dataset-discovery.csv') `
    -DatasetRoot $datasetRoot `
    -OutputDirectory $results
```

Do not pass the historical CSV as the current inventory. The current inventory
must be newly produced and separately named. Do not run broad repository
execution, Task 3, or Task 4 experiments before discovery and reconciliation
are complete.

## Output files

| File | Meaning |
|---|---|
| `dataset-discovery.csv` | One row per visited file/directory, including relative path, classifications, candidate hints, size, and error/skip indicators |
| `dataset-summary.json` | Run ID, counts, byte totals, heuristic definitions, and completion status |
| `dataset-errors.csv` | Enumeration, metadata, or malformed `package.json` errors |
| `discovery.log` | Start/end, errors, and scan events |
| `dataset-manifest.csv` | Eligible file path, byte size, UTC timestamp, SHA-256, hash status, and whether the hash was computed or reused |
| `manifest-errors.csv` | Hashing, file metadata, and manifest enumeration errors; kept separate from discovery errors |
| `manifest.log` | Hash exclusions, errors, and per-run hash totals |
| `repository-comparison.csv` | Historical/current presence and qualification per identifier, duplicate flags, discovery paths; discovery-only candidates are separate |
| `repository-comparison-summary.json` | Historical reported baseline beside the independently counted CSV values and current comparison counts |

Scripts write temporary `.partial` files and publish completed outputs by
replacement only after a run finishes. A cancelled or failed scan can leave
partial temporary files, but should not replace the previous published output.
The output files are promoted separately; use their `RunId` values to verify
they came from the same completed run.

## Interpreting counts

- `FileCount` and `DirectoryCountIncludingRoot` are accessible entries observed
  by the discovery walker. The root itself is one directory.
- `AccessibleFileBytes` sums sizes for files whose metadata could be read; it
  is not a count of unique disk allocation or compressed archive contents.
- `RepositoryCandidateDirectoryCount` is a heuristic: direct `.git`,
  `package.json`, `tsconfig.json`, or TypeScript file. Nested monorepo packages
  may therefore appear as separate candidates. Inspect the paths before
  treating candidates as repositories.
- `GitRepositoryMarkerCount` counts directories with a direct `.git` entry;
  worktrees and inaccessible markers may require manual verification.
- Discovery's TypeScript count covers `.ts`, `.tsx`, `.mts`, and `.cts`,
  including declaration files. It is not the Task 2 percentage or proof of
  repository qualification.
- The manifest excludes common Git, dependency, generated, and build
  directories unless `-IncludeGeneratedDirectories` is used. It also never
  hashes reparse-point entries. Preserve this exclusion policy in reported
  integrity claims.
- Historical counts (430 repositories and 285 qualifying) are reported
  baselines, not forced expected outputs. CSV counts and current counts can
  differ. A qualifying repository is not necessarily installable, buildable,
  or testable.
- In the comparison summary, `NewlyDiscoveredRepositoryCount` means unique
  current-inventory identifiers absent from the historical inventory.
  `DISCOVERY_ONLY` rows are heuristic candidate directories absent from both
  inventories; they are counted separately and are not assumed to be repos.

## Resource expectations and limitations

Discovery must enumerate directory entries across the dataset; the 15 GB
dataset size alone does not determine the time required. Numerous small files,
slow disks, antivirus scanning, and access errors can dominate. SHA-256 reads
each eligible file's full contents once, so a first manifest run reads all
eligible bytes from storage. SSD/HDD speed and contention make a reliable
runtime estimate impossible before discovery. Excluded dependency/build
directories may contain most files; include them only when their hashes are
needed.

Resume uses size and last-write timestamp as metadata identity in addition to
the canonical root and relative path. A file changed while preserving both
metadata values could be incorrectly reused; use a fresh, non-resumed manifest
when the strongest possible revalidation is required. The scripts do not
inspect ZIP contents, establish repository completeness, or prove that
repositories are runnable. Discovery candidates and CSV threshold results
require manual review and documented methodology.

## Manual follow-up required

- Verify the actual dataset layout and identify which directory level denotes
  one repository before comparing counts.
- Inspect the original PowerShell inventory script's extensions, exclusions,
  denominator, threshold rounding, traversal rules, and error handling.
- Review every inaccessible/error row and determine whether relevant dataset
  content was omitted.
- Compare duplicate identifiers and same-named directories using full relative
  paths; do not merge on basename alone.
- Check archive integrity separately if the dataset contains archives. This
  workflow does not extract or validate archive contents.
- Review both manifest exclusions and the `-IncludeGeneratedDirectories`
  option before interpreting hashes as coverage of the entire dataset.
