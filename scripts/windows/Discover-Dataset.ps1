[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$DatasetRoot,
    [string]$OutputDirectory = (Join-Path $env:USERPROFILE "COMP6710-Research-results"),
    [int]$LargeFileThresholdMB = 100
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version 2
Import-Module (Join-Path $PSScriptRoot "Dataset.Common.psm1") -Force

$discoveryColumns = @(
    "RunId", "RelativePath", "EntryType", "Classification", "RepositoryCandidate",
    "CandidateReason", "IsGitRepository", "IsPackageJson", "PackageJsonValid",
    "IsTypeScriptSource", "IsArchive", "IsLargeFile", "SizeBytes", "LastWriteTimeUtc",
    "IsReparsePoint", "IsDependencyDirectory", "IsGeneratedDirectory", "Skipped",
    "SkipReason", "Error"
)
$errorColumns = @("RunId", "TimestampUtc", "Operation", "Path", "Message")
$dependencyDirectoryNames = @("node_modules", "vendor", "bower_components", ".venv", "venv")
$generatedDirectoryNames = @(
    ".git", ".hg", ".svn", "dist", "build", "out", "coverage", ".coverage",
    ".vscode-test", ".next", ".nuxt", ".turbo", "target", "bin", "obj"
)
$archiveExtensions = @(
    ".zip", ".7z", ".rar", ".tar", ".gz", ".tgz", ".bz2", ".tbz", ".tbz2",
    ".xz", ".txz", ".zst", ".cab", ".iso", ".jar", ".war"
)
$typescriptExtensions = @(".ts", ".tsx", ".mts", ".cts")

if ($LargeFileThresholdMB -lt 1) {
    throw "LargeFileThresholdMB must be at least 1."
}
if (-not [System.IO.Directory]::Exists($DatasetRoot)) {
    throw "Dataset root does not exist or is not a directory: $DatasetRoot"
}

$root = ConvertTo-DatasetFullDirectoryPath -Path $DatasetRoot
$rootItem = Get-Item -LiteralPath $root -Force -ErrorAction Stop
if (($rootItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
    throw "Dataset root is a reparse point. Select its resolved physical directory instead: $root"
}

$outputPath = [System.IO.Path]::GetFullPath($OutputDirectory)
Assert-DatasetOutputDirectory -DatasetRoot $root -OutputDirectory $outputPath
[void][System.IO.Directory]::CreateDirectory($outputPath)
Assert-DatasetOutputDirectory -DatasetRoot $root -OutputDirectory $outputPath

$runId = [Guid]::NewGuid().ToString("N")
$discoveryFinal = Join-Path $outputPath "dataset-discovery.csv"
$errorsFinal = Join-Path $outputPath "dataset-errors.csv"
$summaryFinal = Join-Path $outputPath "dataset-summary.json"
$logFinal = Join-Path $outputPath "discovery.log"
$discoveryFile = New-DatasetAtomicCsv -Path $discoveryFinal -Columns $discoveryColumns
$errorsFile = New-DatasetAtomicCsv -Path $errorsFinal -Columns $errorColumns
$logFile = New-DatasetAtomicText -Path $logFinal
$discoveryWriter = $discoveryFile.Writer
$errorsWriter = $errorsFile.Writer
$logWriter = $logFile.Writer

$fileCount = 0L
$directoryCount = 0L
$accessibleBytes = 0L
$typescriptCount = 0L
$archiveCount = 0L
$largeFileCount = 0L
$packageJsonCount = 0L
$validPackageJsonCount = 0L
$gitRepositoryCount = 0L
$candidateCount = 0L
$dependencyDirectoryCount = 0L
$generatedDirectoryCount = 0L
$reparseSkippedCount = 0L
$reparseFileSkippedCount = 0L
$errorCount = 0L
$inaccessiblePathCount = 0L
$duplicateBaseNameCount = 0L
$seenBaseNames = New-Object 'System.Collections.Generic.Dictionary[string,int]' ([StringComparer]::OrdinalIgnoreCase)
$stack = New-Object 'System.Collections.Generic.Stack[string]'
$stack.Push($root)
$largeFileThresholdBytes = [int64]$LargeFileThresholdMB * 1MB
$processedEntries = 0L
$startedUtc = [DateTime]::UtcNow
$completed = $false

$logWriter.WriteLine(("{0} START RunId={1} Root={2}" -f $startedUtc.ToString("o"), $runId, $root))
$logWriter.WriteLine(("Large file threshold: {0} MiB; discovery follows no reparse-point directories." -f $LargeFileThresholdMB))
Write-Host "Read-only dataset discovery started: $root"
Write-Host "Generated outputs will be written outside the dataset: $outputPath"

try {
    while ($stack.Count -gt 0) {
        $directory = $stack.Pop()
        $relativeDirectory = Get-DatasetRelativePath -Root $root -Path $directory
        $directoryName = [System.IO.Path]::GetFileName($directory)
        $isDependencyDirectory = $dependencyDirectoryNames -contains $directoryName
        $isGeneratedDirectory = $generatedDirectoryNames -contains $directoryName
        if ($isDependencyDirectory) { $dependencyDirectoryCount++ }
        if ($isGeneratedDirectory) { $generatedDirectoryCount++ }

        $children = New-Object System.Collections.Generic.List[string]
        try {
            foreach ($childPath in [System.IO.Directory]::EnumerateFileSystemEntries($directory)) {
                $children.Add($childPath)
            }
            $children.Sort([StringComparer]::OrdinalIgnoreCase)
        }
        catch {
            $errorCount++
            $inaccessiblePathCount++
            Write-DatasetError -ErrorWriter $errorsWriter -LogWriter $logWriter `
                -RunId $runId -Operation "EnumerateDirectory" -Path $directory `
                -Message $_.Exception.Message -ErrorColumns $errorColumns
        }

        $hasGitMarker = $false
        $hasPackageManifest = $false
        $hasTsConfig = $false
        $hasDirectTypeScript = $false
        foreach ($childPath in $children) {
            $childName = [System.IO.Path]::GetFileName($childPath)
            if ($childName -eq ".git") { $hasGitMarker = $true }
            if ($childName -eq "package.json") { $hasPackageManifest = $true }
            if ($childName -eq "tsconfig.json") { $hasTsConfig = $true }
            if ($typescriptExtensions -contains [System.IO.Path]::GetExtension($childName).ToLowerInvariant()) {
                $hasDirectTypeScript = $true
            }
        }
        $candidateReasons = New-Object System.Collections.Generic.List[string]
        if ($hasGitMarker) { $candidateReasons.Add("GitMarker") }
        if ($hasPackageManifest) { $candidateReasons.Add("RootPackageJson") }
        if ($hasTsConfig) { $candidateReasons.Add("RootTsConfig") }
        if ($hasDirectTypeScript) { $candidateReasons.Add("DirectTypeScriptFile") }
        $repositoryCandidate = $candidateReasons.Count -gt 0
        if ($repositoryCandidate) { $candidateCount++ }
        if ($hasGitMarker) { $gitRepositoryCount++ }

        $directoryInfo = $null
        try {
            $directoryInfo = New-Object System.IO.DirectoryInfo($directory)
            $directoryInfo.Refresh()
        }
        catch {
            $errorCount++
            Write-DatasetError -ErrorWriter $errorsWriter -LogWriter $logWriter `
                -RunId $runId -Operation "ReadDirectoryMetadata" -Path $directory `
                -Message $_.Exception.Message -ErrorColumns $errorColumns
        }
        $directoryTime = ""
        if ($null -ne $directoryInfo) {
            try { $directoryTime = $directoryInfo.LastWriteTimeUtc.ToString("o") }
            catch { $directoryTime = "" }
        }
        $directoryCount++
        $processedEntries++
        $directoryValues = [ordered]@{
            RunId = $runId
            RelativePath = $relativeDirectory
            EntryType = "Directory"
            Classification = if ($isDependencyDirectory) { "DependencyDirectory" } elseif ($isGeneratedDirectory) { "GeneratedDirectory" } else { "Directory" }
            RepositoryCandidate = $repositoryCandidate
            CandidateReason = [string]::Join(";", $candidateReasons.ToArray())
            IsGitRepository = $hasGitMarker
            IsPackageJson = $false
            PackageJsonValid = ""
            IsTypeScriptSource = $false
            IsArchive = $false
            IsLargeFile = $false
            SizeBytes = ""
            LastWriteTimeUtc = $directoryTime
            IsReparsePoint = $false
            IsDependencyDirectory = $isDependencyDirectory
            IsGeneratedDirectory = $isGeneratedDirectory
            Skipped = $false
            SkipReason = ""
            Error = ""
        }
        Write-DatasetCsvRow -Writer $discoveryWriter -Columns $discoveryColumns -Values $directoryValues

        foreach ($childPath in $children) {
            $processedEntries++
            $baseName = [System.IO.Path]::GetFileName($childPath)
            if ($seenBaseNames.ContainsKey($baseName)) {
                $seenBaseNames[$baseName]++
                $duplicateBaseNameCount++
            }
            else {
                $seenBaseNames.Add($baseName, 1)
            }

            try {
                $attributes = [System.IO.File]::GetAttributes($childPath)
                $isDirectory = ($attributes -band [System.IO.FileAttributes]::Directory) -ne 0
                $isReparsePoint = ($attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0
                if ($isDirectory) {
                    if ($isReparsePoint) {
                        $childName = [System.IO.Path]::GetFileName($childPath)
                        $isDependency = $dependencyDirectoryNames -contains $childName
                        $isGenerated = $generatedDirectoryNames -contains $childName
                        $reparseSkippedCount++
                        $childValues = [ordered]@{
                            RunId = $runId
                            RelativePath = Get-DatasetRelativePath -Root $root -Path $childPath
                            EntryType = "Directory"
                            Classification = if ($isDependency) { "DependencyDirectory" } elseif ($isGenerated) { "GeneratedDirectory" } else { "Directory" }
                            RepositoryCandidate = $false
                            CandidateReason = ""
                            IsGitRepository = $false
                            IsPackageJson = $false
                            PackageJsonValid = ""
                            IsTypeScriptSource = $false
                            IsArchive = $false
                            IsLargeFile = $false
                            SizeBytes = ""
                            LastWriteTimeUtc = ""
                            IsReparsePoint = $true
                            IsDependencyDirectory = $isDependency
                            IsGeneratedDirectory = $isGenerated
                            Skipped = $true
                            SkipReason = "ReparsePointNotFollowed"
                            Error = ""
                        }
                        Write-DatasetCsvRow -Writer $discoveryWriter -Columns $discoveryColumns -Values $childValues
                    }
                    else {
                        $stack.Push($childPath)
                    }
                    continue
                }

                $isFileReparsePoint = ($attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0
                $fileInfo = $null
                $size = ""
                $fileTimestamp = ""
                if ($isFileReparsePoint) {
                    $reparseFileSkippedCount++
                }
                else {
                    $fileInfo = New-Object System.IO.FileInfo($childPath)
                    $fileInfo.Refresh()
                    $size = [int64]$fileInfo.Length
                    $fileTimestamp = $fileInfo.LastWriteTimeUtc.ToString("o")
                    $accessibleBytes += $size
                }
                $fileCount++
                $extension = [System.IO.Path]::GetExtension($baseName).ToLowerInvariant()
                $isPackageJson = $baseName -eq "package.json"
                $isTypeScript = $typescriptExtensions -contains $extension
                $isArchive = $archiveExtensions -contains $extension
                $isLarge = (-not $isFileReparsePoint) -and ($size -ge $largeFileThresholdBytes)
                $classification = "OtherFile"
                if ($isPackageJson -and -not $isFileReparsePoint) {
                    $classification = "PackageManifest"
                    $packageJsonCount++
                }
                elseif ($isTypeScript) {
                    $classification = "TypeScriptSource"
                    $typescriptCount++
                }
                elseif ($isArchive) {
                    $classification = "Archive"
                }
                if ($isArchive) { $archiveCount++ }
                if ($isLarge) { $largeFileCount++ }

                $packageValid = ""
                $fileError = ""
                if ($isPackageJson) {
                    try {
                        $null = ConvertFrom-Json -InputObject ([System.IO.File]::ReadAllText($childPath)) -ErrorAction Stop
                        $packageValid = $true
                        $validPackageJsonCount++
                    }
                    catch {
                        $packageValid = $false
                        $fileError = $_.Exception.Message
                        $errorCount++
                        Write-DatasetError -ErrorWriter $errorsWriter -LogWriter $logWriter `
                            -RunId $runId -Operation "ParsePackageJson" -Path $childPath `
                            -Message $fileError -ErrorColumns $errorColumns
                    }
                }

                $fileValues = [ordered]@{
                    RunId = $runId
                    RelativePath = Get-DatasetRelativePath -Root $root -Path $childPath
                    EntryType = "File"
                    Classification = if ($isLarge -and -not $isPackageJson -and -not $isTypeScript -and -not $isArchive) { "LargeFile" } else { $classification }
                    RepositoryCandidate = $false
                    CandidateReason = ""
                    IsGitRepository = $false
                    IsPackageJson = $isPackageJson
                    PackageJsonValid = $packageValid
                    IsTypeScriptSource = $isTypeScript
                    IsArchive = $isArchive
                    IsLargeFile = $isLarge
                    SizeBytes = $size
                    LastWriteTimeUtc = $fileTimestamp
                    IsReparsePoint = $isFileReparsePoint
                    IsDependencyDirectory = $false
                    IsGeneratedDirectory = $false
                    Skipped = $isFileReparsePoint
                    SkipReason = if ($isFileReparsePoint) { "ReparsePointNotOpened" } else { "" }
                    Error = $fileError
                }
                Write-DatasetCsvRow -Writer $discoveryWriter -Columns $discoveryColumns -Values $fileValues
            }
            catch {
                $errorCount++
                $inaccessiblePathCount++
                Write-DatasetError -ErrorWriter $errorsWriter -LogWriter $logWriter `
                    -RunId $runId -Operation "ReadEntry" -Path $childPath `
                    -Message $_.Exception.Message -ErrorColumns $errorColumns
                $errorValues = [ordered]@{
                    RunId = $runId
                    RelativePath = Get-DatasetRelativePath -Root $root -Path $childPath
                    EntryType = "Unknown"
                    Classification = "Inaccessible"
                    RepositoryCandidate = $false
                    CandidateReason = ""
                    IsGitRepository = $false
                    IsPackageJson = ([System.IO.Path]::GetFileName($childPath) -eq "package.json")
                    PackageJsonValid = ""
                    IsTypeScriptSource = ($typescriptExtensions -contains [System.IO.Path]::GetExtension($childPath).ToLowerInvariant())
                    IsArchive = ($archiveExtensions -contains [System.IO.Path]::GetExtension($childPath).ToLowerInvariant())
                    IsLargeFile = ""
                    SizeBytes = ""
                    LastWriteTimeUtc = ""
                    IsReparsePoint = ""
                    IsDependencyDirectory = $false
                    IsGeneratedDirectory = $false
                    Skipped = $true
                    SkipReason = "MetadataOrEnumerationError"
                    Error = $_.Exception.Message
                }
                Write-DatasetCsvRow -Writer $discoveryWriter -Columns $discoveryColumns -Values $errorValues
            }

            if (($processedEntries % 500) -eq 0) {
                Write-Progress -Activity "Discovering dataset" `
                    -Status ("{0} entries; {1:N0} files; {2:N2} GiB accessible" -f
                        $processedEntries, $fileCount, ($accessibleBytes / 1GB))
            }
        }
    }

    $completedUtc = [DateTime]::UtcNow
    $summary = [ordered]@{
        SchemaVersion = 1
        RunId = $runId
        Status = "COMPLETE"
        DatasetRoot = $root
        OutputDirectory = $outputPath
        StartedUtc = $startedUtc.ToString("o")
        CompletedUtc = $completedUtc.ToString("o")
        DurationSeconds = [Math]::Round(($completedUtc - $startedUtc).TotalSeconds, 3)
        DirectoryCountIncludingRoot = $directoryCount
        FileCount = $fileCount
        AccessibleFileBytes = $accessibleBytes
        AccessibleFileGiB = [Math]::Round(($accessibleBytes / 1GB), 3)
        TypeScriptSourceFileCount = $typescriptCount
        PackageJsonCount = $packageJsonCount
        ValidPackageJsonCount = $validPackageJsonCount
        GitRepositoryMarkerCount = $gitRepositoryCount
        RepositoryCandidateDirectoryCount = $candidateCount
        ArchiveCount = $archiveCount
        LargeFileCount = $largeFileCount
        LargeFileThresholdMB = $LargeFileThresholdMB
        DependencyDirectoryCount = $dependencyDirectoryCount
        GeneratedDirectoryCount = $generatedDirectoryCount
        ReparsePointDirectorySkippedCount = $reparseSkippedCount
        ReparsePointFileSkippedCount = $reparseFileSkippedCount
        DuplicateBaseNameCount = $duplicateBaseNameCount
        InaccessiblePathCount = $inaccessiblePathCount
        ErrorCount = $errorCount
        SymlinkAndJunctionPolicy = "Directory reparse points are recorded and not traversed; file reparse points are recorded but not opened."
        RepositoryCandidatePolicy = "Directory has a direct .git marker, package.json, tsconfig.json, or TypeScript file. This is a discovery heuristic, not a confirmed repository inventory."
        GeneratedArtifacts = @("dataset-discovery.csv", "dataset-summary.json", "dataset-errors.csv", "discovery.log")
    }
    $logWriter.WriteLine(("{0} COMPLETE RunId={1} Files={2} Directories={3} Bytes={4} Errors={5}" -f
        $completedUtc.ToString("o"), $runId, $fileCount, $directoryCount, $accessibleBytes, $errorCount))

    $discoveryWriter.Flush()
    $errorsWriter.Flush()
    $logWriter.Flush()
    $discoveryWriter.Dispose()
    $errorsWriter.Dispose()
    $logWriter.Dispose()
    $discoveryWriter = $null
    $errorsWriter = $null
    $logWriter = $null

    Publish-DatasetAtomicFile -TemporaryPath $discoveryFile.TemporaryPath -Path $discoveryFinal
    Publish-DatasetAtomicFile -TemporaryPath $errorsFile.TemporaryPath -Path $errorsFinal
    Publish-DatasetAtomicFile -TemporaryPath $logFile.TemporaryPath -Path $logFinal

    $summaryTemp = Join-Path $outputPath (".dataset-summary.{0}.{1}.partial" -f $PID, $runId)
    $json = ConvertTo-Json -InputObject $summary -Depth 5
    [System.IO.File]::WriteAllText($summaryTemp, $json + [Environment]::NewLine, (New-Object System.Text.UTF8Encoding($true)))
    Publish-DatasetAtomicFile -TemporaryPath $summaryTemp -Path $summaryFinal
    $completed = $true
}
finally {
    Write-Progress -Activity "Discovering dataset" -Completed
    foreach ($writer in @($discoveryWriter, $errorsWriter, $logWriter)) {
        if ($null -ne $writer) {
            try { $writer.Dispose() } catch { }
        }
    }
}

if (-not $completed) {
    throw "Discovery did not complete. Existing published outputs were not replaced; any .partial files are incomplete."
}

Write-Host ""
Write-Host "Discovery complete."
Write-Host ("  Directories (including root): {0}" -f $directoryCount)
Write-Host ("  Accessible files:             {0}" -f $fileCount)
Write-Host ("  Accessible bytes:             {0:N0} ({1:N2} GiB)" -f $accessibleBytes, ($accessibleBytes / 1GB))
Write-Host ("  Git markers / candidates:     {0} / {1}" -f $gitRepositoryCount, $candidateCount)
Write-Host ("  TypeScript / package.json:    {0} / {1}" -f $typescriptCount, $packageJsonCount)
Write-Host ("  Archives / large files:       {0} / {1}" -f $archiveCount, $largeFileCount)
Write-Host ("  Inaccessible paths / errors:  {0} / {1}" -f $inaccessiblePathCount, $errorCount)
Write-Host ("  Outputs:                      {0}" -f $outputPath)
