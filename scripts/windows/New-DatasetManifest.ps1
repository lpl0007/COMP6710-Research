[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$DatasetRoot,
    [string]$OutputDirectory = (Join-Path $env:USERPROFILE "COMP6710-Research-results"),
    [switch]$IncludeGeneratedDirectories,
    [switch]$Resume
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version 2
Import-Module (Join-Path $PSScriptRoot "Dataset.Common.psm1") -Force

$manifestColumns = @(
    "RunId", "DatasetRoot", "RelativePath", "SizeBytes", "LastWriteTimeUtc",
    "Sha256", "Status", "HashSource"
)
$errorColumns = @("RunId", "TimestampUtc", "Operation", "Path", "Message")
$excludedDirectoryNames = @(
    ".git", ".hg", ".svn", "node_modules", "vendor", "bower_components",
    ".venv", "venv", "dist", "build", "out", "coverage", ".coverage",
    ".vscode-test", ".next", ".nuxt", ".turbo", "target", "bin", "obj"
)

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
$manifestFinal = Join-Path $outputPath "dataset-manifest.csv"
$errorsFinal = Join-Path $outputPath "manifest-errors.csv"
$logFinal = Join-Path $outputPath "manifest.log"
$manifestFile = New-DatasetAtomicCsv -Path $manifestFinal -Columns $manifestColumns
$errorsFile = New-DatasetAtomicCsv -Path $errorsFinal -Columns $errorColumns
$logFile = New-DatasetAtomicText -Path $logFinal
$manifestWriter = $manifestFile.Writer
$errorsWriter = $errorsFile.Writer
$logWriter = $logFile.Writer
$startedUtc = [DateTime]::UtcNow
$completed = $false
$errorCount = 0L
$hashedCount = 0L
$resumedCount = 0L
$skippedDirectoryCount = 0L
$skippedReparseCount = 0L
$fileCount = 0L
$byteCount = 0L

$previousHashes = New-Object 'System.Collections.Generic.Dictionary[string,object]' ([StringComparer]::OrdinalIgnoreCase)
if ($Resume -and [System.IO.File]::Exists($manifestFinal)) {
    try {
        foreach ($row in (Import-Csv -LiteralPath $manifestFinal -ErrorAction Stop)) {
            if ($row.Status -eq "OK" -and $row.Sha256 -match '^[0-9A-Fa-f]{64}$' -and
                [string]::Equals($row.DatasetRoot, $root, [StringComparison]::OrdinalIgnoreCase)) {
                $previousHashes[$row.RelativePath] = $row
            }
        }
    }
    catch {
        throw "Cannot safely resume from the existing manifest '$manifestFinal': $($_.Exception.Message)"
    }
}

$stack = New-Object 'System.Collections.Generic.Stack[string]'
$stack.Push($root)
$logWriter.WriteLine(("{0} START RunId={1} Root={2} Resume={3} IncludeGenerated={4}" -f
    $startedUtc.ToString("o"), $runId, $root, [bool]$Resume, [bool]$IncludeGeneratedDirectories))
$logWriter.WriteLine(("SHA-256 uses a streaming file handle. Generated/dependency directory exclusions: {0}" -f
    [string]::Join(", ", $excludedDirectoryNames)))
Write-Host "Read-only SHA-256 manifest started: $root"
Write-Host ("Generated outputs will be written outside the dataset: {0}" -f $outputPath)

try {
    while ($stack.Count -gt 0) {
        $directory = $stack.Pop()
        $directoryName = [System.IO.Path]::GetFileName($directory)
        if (-not $IncludeGeneratedDirectories -and $excludedDirectoryNames -contains $directoryName) {
            $skippedDirectoryCount++
            $logWriter.WriteLine(("SKIP_DIRECTORY {0}" -f $directory))
            continue
        }

        $entries = New-Object System.Collections.Generic.List[string]
        try {
            foreach ($entry in [System.IO.Directory]::EnumerateFileSystemEntries($directory)) {
                $entries.Add($entry)
            }
            $entries.Sort([StringComparer]::OrdinalIgnoreCase)
        }
        catch {
            $errorCount++
            Write-DatasetError -ErrorWriter $errorsWriter -LogWriter $logWriter `
                -RunId $runId -Operation "EnumerateDirectory" -Path $directory `
                -Message $_.Exception.Message -ErrorColumns $errorColumns
        }

        foreach ($path in $entries) {
            try {
                $attributes = [System.IO.File]::GetAttributes($path)
                $isDirectory = ($attributes -band [System.IO.FileAttributes]::Directory) -ne 0
                $isReparsePoint = ($attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0
                if ($isDirectory) {
                    if ($isReparsePoint) {
                        $skippedReparseCount++
                        $logWriter.WriteLine(("SKIP_REPARSE_DIRECTORY {0}" -f $path))
                    }
                    else {
                        $stack.Push($path)
                    }
                    continue
                }
                if ($isReparsePoint) {
                    $skippedReparseCount++
                    $logWriter.WriteLine(("SKIP_REPARSE_FILE {0}" -f $path))
                    continue
                }

                $fileInfo = New-Object System.IO.FileInfo($path)
                $fileInfo.Refresh()
                $size = [int64]$fileInfo.Length
                $timestamp = $fileInfo.LastWriteTimeUtc.ToString("o")
                $relativePath = Get-DatasetRelativePath -Root $root -Path $path
                $fileCount++
                $byteCount += $size
                $hash = ""
                $status = "OK"
                $hashSource = "COMPUTED"

                if ($Resume -and $previousHashes.ContainsKey($relativePath)) {
                    $previous = $previousHashes[$relativePath]
                    if ([int64]$previous.SizeBytes -eq $size -and
                        [string]::Equals($previous.LastWriteTimeUtc, $timestamp, [StringComparison]::Ordinal) -and
                        $previous.Sha256 -match '^[0-9A-Fa-f]{64}$') {
                        $hash = $previous.Sha256.ToUpperInvariant()
                        $hashSource = "RESUMED_METADATA_MATCH"
                        $resumedCount++
                    }
                }

                if (-not $hash) {
                    $stream = $null
                    $sha = $null
                    try {
                        $stream = [System.IO.File]::Open(
                            $path,
                            [System.IO.FileMode]::Open,
                            [System.IO.FileAccess]::Read,
                            [System.IO.FileShare]::Read
                        )
                        $beforeLength = $stream.Length
                        $beforeTime = (New-Object System.IO.FileInfo($path)).LastWriteTimeUtc.ToString("o")
                        $sha = [System.Security.Cryptography.SHA256]::Create()
                        $computedHash = $sha.ComputeHash($stream)
                        $hash = ([BitConverter]::ToString($computedHash)).Replace("-", "")
                        $afterLength = $stream.Length
                        $afterTime = (New-Object System.IO.FileInfo($path)).LastWriteTimeUtc.ToString("o")
                        if ($beforeLength -ne $afterLength -or
                            $beforeLength -ne $size -or
                            -not [string]::Equals($beforeTime, $afterTime, [StringComparison]::Ordinal)) {
                            $hash = ""
                            $status = "CHANGED_DURING_HASH"
                            $errorCount++
                            Write-DatasetError -ErrorWriter $errorsWriter -LogWriter $logWriter `
                                -RunId $runId -Operation "VerifyStableFile" -Path $path `
                                -Message "File size or last-write time changed during hashing; hash discarded." `
                                -ErrorColumns $errorColumns
                        }
                    }
                    catch {
                        $hash = ""
                        $status = "HASH_FAILED"
                        $errorCount++
                        Write-DatasetError -ErrorWriter $errorsWriter -LogWriter $logWriter `
                            -RunId $runId -Operation "HashFile" -Path $path `
                            -Message $_.Exception.Message -ErrorColumns $errorColumns
                    }
                    finally {
                        if ($null -ne $sha) { $sha.Dispose() }
                        if ($null -ne $stream) { $stream.Dispose() }
                    }
                    if ($status -eq "OK") { $hashedCount++ }
                }

                $values = [ordered]@{
                    RunId = $runId
                    DatasetRoot = $root
                    RelativePath = $relativePath
                    SizeBytes = $size
                    LastWriteTimeUtc = $timestamp
                    Sha256 = $hash
                    Status = $status
                    HashSource = $hashSource
                }
                Write-DatasetCsvRow -Writer $manifestWriter -Columns $manifestColumns -Values $values
            }
            catch {
                $errorCount++
                Write-DatasetError -ErrorWriter $errorsWriter -LogWriter $logWriter `
                    -RunId $runId -Operation "ProcessEntry" -Path $path `
                    -Message $_.Exception.Message -ErrorColumns $errorColumns
                $failedRelativePath = Get-DatasetRelativePath -Root $root -Path $path
                $failureValues = [ordered]@{
                    RunId = $runId
                    DatasetRoot = $root
                    RelativePath = $failedRelativePath
                    SizeBytes = ""
                    LastWriteTimeUtc = ""
                    Sha256 = ""
                    Status = "METADATA_FAILED"
                    HashSource = "NOT_HASHED"
                }
                Write-DatasetCsvRow -Writer $manifestWriter -Columns $manifestColumns -Values $failureValues
            }

            if (($fileCount % 100) -eq 0 -and $fileCount -gt 0) {
                Write-Progress -Activity "Hashing dataset" `
                    -Status ("{0} files; {1:N2} GiB read; {2} reused" -f
                        $fileCount, ($byteCount / 1GB), $resumedCount)
            }
        }
    }

    $completedUtc = [DateTime]::UtcNow
    $logWriter.WriteLine(("{0} COMPLETE RunId={1} Files={2} Bytes={3} Computed={4} Reused={5} Errors={6}" -f
        $completedUtc.ToString("o"), $runId, $fileCount, $byteCount, $hashedCount, $resumedCount, $errorCount))
    $manifestWriter.Flush()
    $errorsWriter.Flush()
    $logWriter.Flush()
    $manifestWriter.Dispose()
    $errorsWriter.Dispose()
    $logWriter.Dispose()
    $manifestWriter = $null
    $errorsWriter = $null
    $logWriter = $null

    Publish-DatasetAtomicFile -TemporaryPath $manifestFile.TemporaryPath -Path $manifestFinal
    Publish-DatasetAtomicFile -TemporaryPath $errorsFile.TemporaryPath -Path $errorsFinal
    Publish-DatasetAtomicFile -TemporaryPath $logFile.TemporaryPath -Path $logFinal
    $completed = $true
}
finally {
    Write-Progress -Activity "Hashing dataset" -Completed
    foreach ($writer in @($manifestWriter, $errorsWriter, $logWriter)) {
        if ($null -ne $writer) {
            try { $writer.Dispose() } catch { }
        }
    }
}

if (-not $completed) {
    throw "Manifest did not complete. Existing published outputs were not replaced; any .partial files are incomplete."
}

Write-Host ""
Write-Host "SHA-256 manifest complete."
Write-Host ("  Files eligible: {0}; bytes: {1:N0}" -f $fileCount, $byteCount)
Write-Host ("  Newly hashed: {0}; resumed from matching metadata: {1}" -f $hashedCount, $resumedCount)
Write-Host ("  Excluded directories: {0}; skipped reparse points: {1}; errors: {2}" -f
    $skippedDirectoryCount, $skippedReparseCount, $errorCount)
Write-Host ("  Manifest: {0}" -f $manifestFinal)
