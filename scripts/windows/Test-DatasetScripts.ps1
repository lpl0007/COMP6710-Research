[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
Set-StrictMode -Version 2
$scriptDirectory = $PSScriptRoot
$discoverScript = Join-Path $scriptDirectory "Discover-Dataset.ps1"
$manifestScript = Join-Path $scriptDirectory "New-DatasetManifest.ps1"
$compareScript = Join-Path $scriptDirectory "Compare-DatasetInventory.ps1"
$testRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("comp6710-dataset-test-" + [Guid]::NewGuid().ToString("N"))
$fixtureRoot = Join-Path $testRoot "fixture"
$outputRoot = Join-Path $testRoot "results"
[void][System.IO.Directory]::CreateDirectory($fixtureRoot)
[void][System.IO.Directory]::CreateDirectory($outputRoot)

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw "ASSERTION FAILED: $Message" }
}

function Get-FileSha256 {
    param([string]$Path)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $stream = [System.IO.File]::OpenRead($Path)
    try { return ([BitConverter]::ToString($sha.ComputeHash($stream))).Replace("-", "") }
    finally {
        $stream.Dispose()
        $sha.Dispose()
    }
}

try {
    foreach ($scriptPath in @($discoverScript, $manifestScript, $compareScript, (Join-Path $scriptDirectory "Dataset.Common.psm1"))) {
        $tokens = $null
        $parseErrors = $null
        [void][System.Management.Automation.Language.Parser]::ParseFile($scriptPath, [ref]$tokens, [ref]$parseErrors)
        Assert-True ($parseErrors.Count -eq 0) ("PowerShell 5.1 parser errors in {0}: {1}" -f
            $scriptPath, [string]::Join("; ", @($parseErrors | ForEach-Object { $_.Message })))
    }

    $repoA = Join-Path $fixtureRoot "repo-a"
    $repoB = Join-Path $fixtureRoot "repo-b"
    $nestedA = Join-Path $repoA "src"
    $nestedB = Join-Path $repoB "src"
    $brokenPackage = Join-Path $repoB "broken-package"
    foreach ($directory in @($nestedA, $nestedB, $brokenPackage, (Join-Path $repoA ".git"), (Join-Path $repoA "node_modules"))) {
        [void][System.IO.Directory]::CreateDirectory($directory)
    }
    [System.IO.File]::WriteAllText((Join-Path $repoA "package.json"), '{"name":"repo-a"}')
    [System.IO.File]::WriteAllText((Join-Path $repoB "package.json"), '{"name":"repo-b"}')
    [System.IO.File]::WriteAllText((Join-Path $brokenPackage "package.json"), "{")
    [System.IO.File]::WriteAllText((Join-Path $repoA ".git\config"), "[core]`n")
    [System.IO.File]::WriteAllText((Join-Path $repoA "src\duplicate.ts"), "export const a = 1;`n")
    [System.IO.File]::WriteAllText((Join-Path $repoB "src\duplicate.ts"), "export const b = 2;`n")
    [System.IO.File]::WriteAllText((Join-Path $repoA "node_modules\excluded.js"), "excluded")
    [System.IO.File]::WriteAllText((Join-Path $repoA "archive.zip"), "zip-signature-not-required-for-classification")
    [System.IO.File]::WriteAllText((Join-Path $repoA "malformed.json"), "{")
    $externalTarget = Join-Path $testRoot "external-target"
    [void][System.IO.Directory]::CreateDirectory($externalTarget)
    [System.IO.File]::WriteAllText((Join-Path $externalTarget "outside.ts"), "must not be followed")
    $fileLink = Join-Path $repoA "external-link.ts"
    $directoryLink = Join-Path $fixtureRoot "external-directory-link"
    $fileLinkCreated = $false
    $directoryLinkCreated = $false
    try {
        New-Item -ItemType SymbolicLink -Path $fileLink -Target (Join-Path $externalTarget "outside.ts") -ErrorAction Stop | Out-Null
        $fileLinkCreated = $true
    }
    catch { Write-Warning ("File symbolic-link fixture unavailable: {0}" -f $_.Exception.Message) }
    try {
        New-Item -ItemType SymbolicLink -Path $directoryLink -Target $externalTarget -ErrorAction Stop | Out-Null
        $directoryLinkCreated = $true
    }
    catch { Write-Warning ("Directory symbolic-link fixture unavailable: {0}" -f $_.Exception.Message) }

    $largePath = Join-Path $repoA "large.bin"
    $largeStream = [System.IO.File]::Open($largePath, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write)
    try {
        $buffer = New-Object byte[] (1MB)
        for ($i = 0; $i -lt 3; $i++) { $largeStream.Write($buffer, 0, $buffer.Length) }
    }
    finally { $largeStream.Dispose() }

    & $discoverScript -DatasetRoot $fixtureRoot -OutputDirectory $outputRoot -LargeFileThresholdMB 1
    if (-not $?) { throw "Discovery script reported failure." }
    $discoveryPath = Join-Path $outputRoot "dataset-discovery.csv"
    $discovery = @(Import-Csv -LiteralPath $discoveryPath)
    Assert-True ($discovery.Count -gt 0) "Discovery must produce records."
    Assert-True (@($discovery | Where-Object { $_.RelativePath -eq "repo-a/src/duplicate.ts" }).Count -eq 1) "Relative paths must preserve nested location."
    Assert-True (@($discovery | Where-Object { $_.RelativePath -eq "repo-b/src/duplicate.ts" }).Count -eq 1) "Same basenames in separate directories must remain distinguishable."
    Assert-True (@($discovery | Where-Object { $_.RelativePath -eq "repo-a/.git" -and $_.IsGeneratedDirectory -eq "True" }).Count -eq 1) "Generated directory must be classified."
    Assert-True (@($discovery | Where-Object { $_.RelativePath -eq "repo-a/node_modules" -and $_.IsDependencyDirectory -eq "True" }).Count -eq 1) "Dependency directory must be classified."
    Assert-True (@($discovery | Where-Object { $_.RelativePath -eq "repo-a/large.bin" -and $_.IsLargeFile -eq "True" }).Count -eq 1) "Large files must be detected."
    Assert-True (@($discovery | Where-Object { $_.RelativePath -eq "repo-a/package.json" -and $_.PackageJsonValid -eq "True" }).Count -eq 1) "Package JSON must be parsed as valid."
    Assert-True (@($discovery | Where-Object { $_.RelativePath -eq "repo-a/archive.zip" -and $_.IsArchive -eq "True" }).Count -eq 1) "Archive extensions must be classified."
    Assert-True (@($discovery | Where-Object { $_.RelativePath -eq "repo-a/malformed.json" }).Count -eq 1) "Unknown JSON content must remain inventoried."
    if ($fileLinkCreated) {
        Assert-True (@($discovery | Where-Object { $_.RelativePath -eq "repo-a/external-link.ts" -and $_.Skipped -eq "True" -and $_.IsReparsePoint -eq "True" }).Count -eq 1) "File links must be recorded but not opened."
    }
    if ($directoryLinkCreated) {
        Assert-True (@($discovery | Where-Object { $_.RelativePath -eq "external-directory-link" -and $_.Skipped -eq "True" }).Count -eq 1) "Directory links must be recorded but not traversed."
        Assert-True (@($discovery | Where-Object { $_.RelativePath -like "external-directory-link/*" }).Count -eq 0) "Directory link targets must not be followed."
    }
    Assert-True (@($discovery | Where-Object { $_.RelativePath -eq "repo-b/broken-package/package.json" -and $_.PackageJsonValid -eq "False" }).Count -eq 1) "Malformed package manifests must be retained and flagged."
    Assert-True (@((Import-Csv -LiteralPath (Join-Path $outputRoot "dataset-errors.csv")) | Where-Object { $_.Operation -eq "ParsePackageJson" }).Count -eq 1) "Malformed package errors must be logged."
    $unsafeOutputRejected = $false
    try {
        & $discoverScript -DatasetRoot $fixtureRoot -OutputDirectory (Join-Path $fixtureRoot "unsafe-results")
    }
    catch { $unsafeOutputRejected = $true }
    Assert-True $unsafeOutputRejected "Generated outputs must not be written inside the dataset."

    & $manifestScript -DatasetRoot $fixtureRoot -OutputDirectory $outputRoot
    if (-not $?) { throw "Manifest script reported failure." }
    $manifestPath = Join-Path $outputRoot "dataset-manifest.csv"
    $manifest = @(Import-Csv -LiteralPath $manifestPath)
    $largeRow = @($manifest | Where-Object { $_.RelativePath -eq "repo-a/large.bin" })
    Assert-True ($largeRow.Count -eq 1) "Large file must be included in the hash manifest."
    Assert-True ($largeRow[0].Sha256 -eq (Get-FileSha256 -Path $largePath)) "Large-file hash must match a known streamed hash."
    Assert-True (@($manifest | Where-Object { $_.RelativePath -like "repo-a/node_modules/*" }).Count -eq 0) "Generated/dependency contents must be excluded by default."
    Assert-True (@($manifest | Where-Object { $_.RelativePath -eq "repo-a/src/duplicate.ts" }).Count -eq 1) "Manifest relative paths must be unique."
    Assert-True (@($manifest | Where-Object { $_.RelativePath -eq "repo-a/external-link.ts" -or $_.RelativePath -like "external-directory-link/*" }).Count -eq 0) "Manifest must not follow reparse-point files or directories."

    & $manifestScript -DatasetRoot $fixtureRoot -OutputDirectory $outputRoot -Resume
    if (-not $?) { throw "Resumed manifest script reported failure." }
    $resumed = @(Import-Csv -LiteralPath $manifestPath)
    Assert-True (@($resumed | Where-Object { $_.HashSource -eq "RESUMED_METADATA_MATCH" }).Count -eq $resumed.Count) "Unchanged files must be safely reused on resume."

    $lockedPath = Join-Path $repoA "temporarily-locked.bin"
    [System.IO.File]::WriteAllText($lockedPath, "locked while the manifest runs")
    $exclusiveLock = [System.IO.File]::Open(
        $lockedPath,
        [System.IO.FileMode]::Open,
        [System.IO.FileAccess]::ReadWrite,
        [System.IO.FileShare]::None
    )
    try {
        & $manifestScript -DatasetRoot $fixtureRoot -OutputDirectory $outputRoot
        if (-not $?) { throw "Manifest script reported failure during locked-file test." }
    }
    finally { $exclusiveLock.Dispose() }
    $lockedManifest = @(Import-Csv -LiteralPath $manifestPath)
    Assert-True (@($lockedManifest | Where-Object { $_.RelativePath -eq "repo-a/temporarily-locked.bin" -and $_.Status -eq "HASH_FAILED" }).Count -eq 1) "Unreadable/locked files must be reported without aborting the full scan."
    Assert-True ([System.IO.File]::Exists((Join-Path $outputRoot "manifest-errors.csv"))) "Hash errors must be kept separate from discovery errors."

    $interruptFixture = Join-Path $testRoot "interrupt-fixture"
    [void][System.IO.Directory]::CreateDirectory($interruptFixture)
    for ($i = 0; $i -lt 4000; $i++) {
        [System.IO.File]::WriteAllText((Join-Path $interruptFixture ("item-{0:D5}.txt" -f $i)), "x")
    }
    $publishedDiscovery = [System.IO.File]::ReadAllBytes($discoveryPath)
    $powershellExe = (Get-Process -Id $PID).Path
    $stdoutPath = Join-Path $testRoot "interrupted.stdout.log"
    $stderrPath = Join-Path $testRoot "interrupted.stderr.log"
    $child = Start-Process -FilePath $powershellExe -ArgumentList @(
        "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", ('"{0}"' -f $discoverScript),
        "-DatasetRoot", ('"{0}"' -f $interruptFixture),
        "-OutputDirectory", ('"{0}"' -f $outputRoot)
    ) -PassThru -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath
    $partialSeen = $false
    for ($attempt = 0; $attempt -lt 200; $attempt++) {
        if (@(Get-ChildItem -LiteralPath $outputRoot -Filter "*.partial" -Force -ErrorAction SilentlyContinue).Count -gt 0) {
            $partialSeen = $true
            break
        }
        if ($child.HasExited) { break }
        Start-Sleep -Milliseconds 25
    }
    Assert-True $partialSeen "Subprocess must expose a temporary output while scanning."
    Start-Sleep -Milliseconds 100
    if (-not $child.HasExited) {
        Stop-Process -Id $child.Id -Force
        $child.WaitForExit()
    }
    $afterInterrupt = [System.IO.File]::ReadAllBytes($discoveryPath)
    Assert-True ([Convert]::ToBase64String($publishedDiscovery) -eq [Convert]::ToBase64String($afterInterrupt)) "Interrupted scan must preserve the previous published discovery CSV."

    $historicalPath = Join-Path $testRoot "historical.csv"
    $currentPath = Join-Path $testRoot "current.csv"
    [System.IO.File]::WriteAllText($historicalPath, "Repository,TypeScriptPercent,Meets5Percent`nrepo-a,8,True`nrepo-a,2,False`nrepo-old,6,True`n")
    [System.IO.File]::WriteAllText($currentPath, "Repository,TypeScriptPercent,Meets5Percent`nrepo-a,8,True`nrepo-a,2,False`nrepo-new,7,True`n")
    & $compareScript -HistoricalCsv $historicalPath -CurrentInventoryCsv $currentPath `
        -DiscoveryCsv $discoveryPath -DatasetRoot $fixtureRoot -OutputDirectory $outputRoot
    if (-not $?) { throw "Comparison script reported failure." }
    $comparison = @(Import-Csv -LiteralPath (Join-Path $outputRoot "repository-comparison.csv"))
    Assert-True (@($comparison | Where-Object { $_.Repository -eq "repo-a" -and $_.ComparisonStatus -eq "IN_BOTH_INVENTORIES" -and $_.DuplicateIdentifier -eq "True" -and $_.HistoricalQualificationConflict -eq "True" -and $_.CurrentQualificationConflict -eq "True" }).Count -eq 1) "Comparison must flag duplicate identifiers and conflicting threshold values."
    Assert-True (@($comparison | Where-Object { $_.Repository -eq "repo-new" -and $_.ComparisonStatus -eq "CURRENT_ONLY" }).Count -eq 1) "Comparison must report current-only repositories."
    Assert-True (@($comparison | Where-Object { $_.Repository -eq "repo-b" -and $_.ComparisonStatus -eq "DISCOVERY_ONLY" }).Count -eq 1) "Discovery-only candidate directories must not be mislabeled as current inventory entries."

    $originalManifest = [System.IO.File]::ReadAllBytes($manifestPath)
    $failed = $false
    try {
        & $manifestScript -DatasetRoot (Join-Path $testRoot "missing-root") -OutputDirectory $outputRoot
    }
    catch { $failed = $true }
    Assert-True $failed "Missing input root must fail explicitly."
    $afterFailure = [System.IO.File]::ReadAllBytes($manifestPath)
    Assert-True ([Convert]::ToBase64String($originalManifest) -eq [Convert]::ToBase64String($afterFailure)) "Failed run must not corrupt the previously published manifest."

    $emptyRoot = Join-Path $fixtureRoot "empty"
    [void][System.IO.Directory]::CreateDirectory($emptyRoot)
    $emptyOutput = Join-Path $testRoot "empty-results"
    & $discoverScript -DatasetRoot $emptyRoot -OutputDirectory $emptyOutput
    if (-not $?) { throw "Empty-directory discovery reported failure." }
    $emptySummary = Get-Content -LiteralPath (Join-Path $emptyOutput "dataset-summary.json") -Raw | ConvertFrom-Json
    Assert-True ($emptySummary.FileCount -eq 0 -and $emptySummary.DirectoryCountIncludingRoot -eq 1) "Empty root counts must be well-defined."

    Write-Host "All executable dataset script fixture checks passed."
    Write-Host ("Symlink fixture created: file={0}, directory={1}." -f $fileLinkCreated, $directoryLinkCreated)
}
finally {
    if ([System.IO.Directory]::Exists($testRoot)) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}
