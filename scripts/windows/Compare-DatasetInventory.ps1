[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$HistoricalCsv,
    [Parameter(Mandatory = $true)][string]$CurrentInventoryCsv,
    [Parameter(Mandatory = $true)][string]$DiscoveryCsv,
    [Parameter(Mandatory = $true)][string]$DatasetRoot,
    [string]$OutputDirectory = (Join-Path $env:USERPROFILE "COMP6710-Research-results"),
    [int]$ReportedHistoricalRepositoryCount = 430,
    [int]$ReportedHistoricalQualifyingCount = 285
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version 2
Import-Module (Join-Path $PSScriptRoot "Dataset.Common.psm1") -Force

foreach ($inputPath in @($HistoricalCsv, $CurrentInventoryCsv, $DiscoveryCsv)) {
    if (-not [System.IO.File]::Exists($inputPath)) {
        throw "Required input file does not exist: $inputPath"
    }
}
$outputPath = [System.IO.Path]::GetFullPath($OutputDirectory)
Assert-DatasetOutputDirectory -DatasetRoot $DatasetRoot -OutputDirectory $outputPath
[void][System.IO.Directory]::CreateDirectory($outputPath)
Assert-DatasetOutputDirectory -DatasetRoot $DatasetRoot -OutputDirectory $outputPath

function Get-RepositoryField {
    param([Parameter(Mandatory = $true)][object]$Row, [Parameter(Mandatory = $true)][string]$FilePath)
    foreach ($name in @("Repository", "RepositoryName", "Name")) {
        if ($Row.PSObject.Properties.Name -contains $name -and -not [string]::IsNullOrWhiteSpace([string]$Row.$name)) {
            return ([string]$Row.$name).Trim()
        }
    }
    throw "No Repository/RepositoryName/Name field found in: $FilePath"
}

function ConvertTo-NullableBoolean {
    param([AllowNull()][object]$Value)
    if ($null -eq $Value -or [string]::IsNullOrWhiteSpace([string]$Value)) { return $null }
    $text = ([string]$Value).Trim()
    if ($text -match '^(?i:true|yes|y|1|passed|pass)$') { return $true }
    if ($text -match '^(?i:false|no|n|0|failed|fail)$') { return $false }
    return $null
}

function Get-QualifyingValue {
    param([Parameter(Mandatory = $true)][object]$Row, [Parameter(Mandatory = $true)][string]$FilePath)
    foreach ($name in @("Meets5Percent", "MeetsThreshold", "Qualifies")) {
        if ($Row.PSObject.Properties.Name -contains $name) {
            $parsed = ConvertTo-NullableBoolean -Value $Row.$name
            if ($null -ne $parsed) { return $parsed }
        }
    }
    foreach ($name in @("TypeScriptPercent", "TypeScriptPercentage", "TsPercent")) {
        if ($Row.PSObject.Properties.Name -contains $name) {
            $number = 0.0
            if ([double]::TryParse(
                [string]$Row.$name,
                [System.Globalization.NumberStyles]::Float,
                [System.Globalization.CultureInfo]::InvariantCulture,
                [ref]$number
            )) {
                return ($number -ge 5.0)
            }
        }
    }
    throw "No recognizable threshold or TypeScript percentage field found in: $FilePath"
}

function Add-IndexedRows {
    param(
        [Parameter(Mandatory = $true)][object[]]$Rows,
        [Parameter(Mandatory = $true)][string]$FilePath,
        [Parameter(Mandatory = $true)][System.Collections.IDictionary]$Index,
        [Parameter(Mandatory = $true)][string]$Kind
    )
    foreach ($row in $Rows) {
        if ($Kind -eq "Discovery") {
            if ($row.PSObject.Properties.Name -notcontains "RepositoryCandidate" -or
                $row.PSObject.Properties.Name -notcontains "RelativePath") {
                throw "Discovery CSV must contain RepositoryCandidate and RelativePath: $FilePath"
            }
            if ((ConvertTo-NullableBoolean -Value $row.RepositoryCandidate) -ne $true) {
                continue
            }
            $relative = ([string]$row.RelativePath).Trim("/")
            if ([string]::IsNullOrWhiteSpace($relative) -or $relative -eq ".") {
                continue
            }
            $segments = $relative.Split("/")
            $name = $segments[$segments.Length - 1]
        }
        else {
            $name = Get-RepositoryField -Row $row -FilePath $FilePath
        }
        $key = $name.ToLowerInvariant()
        if (-not $Index.Contains($key)) {
            $Index[$key] = [ordered]@{
                Name = $name
                Count = 0
                Qualifying = $false
                HasQualification = $false
                QualificationConflict = $false
                Paths = New-Object System.Collections.Generic.List[string]
            }
        }
        $record = $Index[$key]
        $record.Count++
        if ($Kind -eq "Historical" -or $Kind -eq "Current") {
            $qualifies = Get-QualifyingValue -Row $row -FilePath $FilePath
            if ($record.HasQualification -and $record.Qualifying -ne $qualifies) {
                $record.QualificationConflict = $true
            }
            $record.Qualifying = $record.Qualifying -or $qualifies
            $record.HasQualification = $true
        }
        if ($Kind -eq "Discovery") {
            if (-not $record.Paths.Contains($relative)) {
                $record.Paths.Add($relative)
            }
        }
    }
}

$historicalRows = @(Import-Csv -LiteralPath $HistoricalCsv -ErrorAction Stop)
$currentRows = @(Import-Csv -LiteralPath $CurrentInventoryCsv -ErrorAction Stop)
$discoveryRows = @(Import-Csv -LiteralPath $DiscoveryCsv -ErrorAction Stop)
if ($historicalRows.Count -eq 0 -or $null -eq $historicalRows[0]) { throw "Historical CSV has no data rows: $HistoricalCsv" }
if ($currentRows.Count -eq 0 -or $null -eq $currentRows[0]) { throw "Current inventory CSV has no data rows: $CurrentInventoryCsv" }
if ($discoveryRows.Count -eq 0 -or $null -eq $discoveryRows[0]) { throw "Discovery CSV has no rows: $DiscoveryCsv" }

$historical = [ordered]@{}
$current = [ordered]@{}
$discovered = [ordered]@{}
Add-IndexedRows -Rows $historicalRows -FilePath $HistoricalCsv -Index $historical -Kind "Historical"
Add-IndexedRows -Rows $currentRows -FilePath $CurrentInventoryCsv -Index $current -Kind "Current"
Add-IndexedRows -Rows $discoveryRows -FilePath $DiscoveryCsv -Index $discovered -Kind "Discovery"

$allKeys = New-Object System.Collections.Generic.SortedSet[string] ([StringComparer]::OrdinalIgnoreCase)
foreach ($key in $historical.Keys) { [void]$allKeys.Add($key) }
foreach ($key in $current.Keys) { [void]$allKeys.Add($key) }
foreach ($key in $discovered.Keys) {
    if ($discovered[$key].Paths.Count -gt 0) { [void]$allKeys.Add($key) }
}

$reportRows = New-Object System.Collections.Generic.List[object]
$bothCount = 0
$historicalOnlyCount = 0
$currentOnlyCount = 0
$discoveryOnlyCount = 0
$newlyQualifyingCount = 0
$duplicateIdentifierCount = 0
$historicalDuplicateIdentifierCount = 0
$currentDuplicateIdentifierCount = 0
$discoveryDuplicateNameCount = 0
$historicalDuplicateRowCount = 0
$currentDuplicateRowCount = 0
$discoveryCandidateDirectoryCount = 0
$discoveryMissingCount = 0
$currentQualifyingCount = 0
$historicalQualifyingCount = 0
$runId = [Guid]::NewGuid().ToString("N")
foreach ($key in $historical.Keys) {
    if ($historical[$key].Qualifying) { $historicalQualifyingCount++ }
}
foreach ($key in $current.Keys) {
    if ($current[$key].Qualifying) { $currentQualifyingCount++ }
}
foreach ($key in $historical.Keys) {
    if ($historical[$key].Count -gt 1) {
        $historicalDuplicateIdentifierCount++
        $historicalDuplicateRowCount += ($historical[$key].Count - 1)
    }
}
foreach ($key in $current.Keys) {
    if ($current[$key].Count -gt 1) {
        $currentDuplicateIdentifierCount++
        $currentDuplicateRowCount += ($current[$key].Count - 1)
    }
}
foreach ($key in $discovered.Keys) {
    if ($discovered[$key].Paths.Count -gt 1) { $discoveryDuplicateNameCount++ }
}

foreach ($key in $allKeys) {
    $inHistorical = $historical.Contains($key)
    $inCurrent = $current.Contains($key)
    $inDiscovered = $discovered.Contains($key) -and $discovered[$key].Paths.Count -gt 0
    $historicalRecord = if ($inHistorical) { $historical[$key] } else { $null }
    $currentRecord = if ($inCurrent) { $current[$key] } else { $null }
    $discoveryRecord = if ($inDiscovered) { $discovered[$key] } else { $null }
    $displayName = if ($inCurrent) { $currentRecord.Name } elseif ($inHistorical) { $historicalRecord.Name } else { $discoveryRecord.Name }
    if ($inHistorical -and $inCurrent) { $bothCount++ }
    elseif ($inHistorical) { $historicalOnlyCount++ }
    elseif ($inCurrent) { $currentOnlyCount++ }
    else { $discoveryOnlyCount++ }
    if ($inCurrent -and $currentRecord.Qualifying -and
        (-not $inHistorical -or -not $historicalRecord.Qualifying)) {
        $newlyQualifyingCount++
    }
    $historicalDuplicate = $inHistorical -and $historicalRecord.Count -gt 1
    $currentDuplicate = $inCurrent -and $currentRecord.Count -gt 1
    $discoveryDuplicate = $inDiscovered -and $discoveryRecord.Paths.Count -gt 1
    $hasDuplicate = $historicalDuplicate -or $currentDuplicate -or $discoveryDuplicate
    if ($hasDuplicate) { $duplicateIdentifierCount++ }
    if ($inHistorical -and -not $inDiscovered) { $discoveryMissingCount++ }
    if ($inDiscovered) { $discoveryCandidateDirectoryCount += $discoveryRecord.Paths.Count }

    $status = if ($inHistorical -and $inCurrent) { "IN_BOTH_INVENTORIES" }
        elseif ($inHistorical) { "HISTORICAL_ONLY" }
        elseif ($inCurrent) { "CURRENT_ONLY" }
        else { "DISCOVERY_ONLY" }
    $paths = ""
    if ($inDiscovered) { $paths = [string]::Join(";", $discoveryRecord.Paths.ToArray()) }
    $reportRows.Add([pscustomobject][ordered]@{
        RunId = $runId
        Repository = $displayName
        ComparisonStatus = $status
        HistoricalPresent = $inHistorical
        CurrentPresent = $inCurrent
        DiscoveryCandidatePresent = $inDiscovered
        HistoricalQualifies = if ($inHistorical) { $historicalRecord.Qualifying } else { "" }
        CurrentQualifies = if ($inCurrent) { $currentRecord.Qualifying } else { "" }
        HistoricalQualificationConflict = if ($inHistorical) { $historicalRecord.QualificationConflict } else { "" }
        CurrentQualificationConflict = if ($inCurrent) { $currentRecord.QualificationConflict } else { "" }
        HistoricalRowCount = if ($inHistorical) { $historicalRecord.Count } else { 0 }
        CurrentRowCount = if ($inCurrent) { $currentRecord.Count } else { 0 }
        HistoricalDuplicateIdentifier = $historicalDuplicate
        CurrentDuplicateIdentifier = $currentDuplicate
        DuplicateDiscoveryName = $discoveryDuplicate
        DuplicateIdentifier = $hasDuplicate
        DiscoveryRelativePaths = $paths
    })
}

$comparisonPath = Join-Path $outputPath "repository-comparison.csv"
$comparisonColumns = @(
    "RunId", "Repository", "ComparisonStatus", "HistoricalPresent", "CurrentPresent",
    "DiscoveryCandidatePresent", "HistoricalQualifies", "CurrentQualifies",
    "HistoricalQualificationConflict", "CurrentQualificationConflict",
    "HistoricalRowCount", "CurrentRowCount", "HistoricalDuplicateIdentifier",
    "CurrentDuplicateIdentifier", "DuplicateDiscoveryName", "DuplicateIdentifier",
    "DiscoveryRelativePaths"
)
$comparisonFile = New-DatasetAtomicCsv -Path $comparisonPath -Columns $comparisonColumns
try {
    foreach ($row in $reportRows) {
        $values = [ordered]@{}
        foreach ($column in $comparisonColumns) { $values[$column] = $row.$column }
        Write-DatasetCsvRow -Writer $comparisonFile.Writer -Columns $comparisonColumns -Values $values
    }
    $comparisonFile.Writer.Flush()
    $comparisonFile.Writer.Dispose()
    Publish-DatasetAtomicFile -TemporaryPath $comparisonFile.TemporaryPath -Path $comparisonPath
}
finally {
    if ($null -ne $comparisonFile.Writer) {
        try { $comparisonFile.Writer.Dispose() } catch { }
    }
}

$summary = [ordered]@{
    SchemaVersion = 1
    RunId = $runId
    HistoricalCsv = [System.IO.Path]::GetFullPath($HistoricalCsv)
    CurrentInventoryCsv = [System.IO.Path]::GetFullPath($CurrentInventoryCsv)
    DiscoveryCsv = [System.IO.Path]::GetFullPath($DiscoveryCsv)
    DatasetRoot = ConvertTo-DatasetFullDirectoryPath -Path $DatasetRoot
    ReportedHistoricalRepositoryCount = $ReportedHistoricalRepositoryCount
    HistoricalRows = $historicalRows.Count
    HistoricalUniqueRepositories = $historical.Count
    ReportedHistoricalQualifyingCount = $ReportedHistoricalQualifyingCount
    HistoricalQualifyingUniqueRepositories = $historicalQualifyingCount
    CurrentRows = $currentRows.Count
    CurrentUniqueRepositories = $current.Count
    NewlyDiscoveredRepositoryCount = $currentOnlyCount
    DiscoveryCandidateNotInEitherInventoryCount = $discoveryOnlyCount
    CurrentQualifyingUniqueRepositories = $currentQualifyingCount
    NewlyQualifyingRepositoryCount = $newlyQualifyingCount
    AppearingInBothInventories = $bothCount
    MissingFromCurrentInventory = $historicalOnlyCount
    MissingFromHistoricalInventory = $currentOnlyCount
    HistoricalRepositoriesWithoutDiscoveryCandidate = $discoveryMissingCount
    DuplicateIdentifierCount = $duplicateIdentifierCount
    HistoricalDuplicateIdentifierCount = $historicalDuplicateIdentifierCount
    CurrentDuplicateIdentifierCount = $currentDuplicateIdentifierCount
    HistoricalDuplicateRowsBeyondUniqueCount = $historicalDuplicateRowCount
    CurrentDuplicateRowsBeyondUniqueCount = $currentDuplicateRowCount
    DuplicateDiscoveryCandidateNameCount = $discoveryDuplicateNameCount
    DiscoveryRepositoryCandidateDirectories = $discoveryCandidateDirectoryCount
    CountsAreNotForcedToHistoricalBaseline = $true
    NewlyDiscoveredDefinition = "Current-inventory identifiers absent from the historical inventory."
    RunnableStatusInferred = $false
    ThresholdMethodNote = "Current qualification is read from the current inventory; this comparison does not infer runnable status."
    OutputCsv = $comparisonPath
}
$summaryPath = Join-Path $outputPath "repository-comparison-summary.json"
$summaryTemp = Join-Path $outputPath (".repository-comparison-summary.{0}.{1}.partial" -f $PID, $runId)
[System.IO.File]::WriteAllText(
    $summaryTemp,
    (ConvertTo-Json -InputObject $summary -Depth 5) + [Environment]::NewLine,
    (New-Object System.Text.UTF8Encoding($true))
)
Publish-DatasetAtomicFile -TemporaryPath $summaryTemp -Path $summaryPath

Write-Host "Inventory reconciliation complete."
Write-Host ("  Historical reported baseline: {0} repositories / {1} qualifying" -f
    $ReportedHistoricalRepositoryCount, $ReportedHistoricalQualifyingCount)
Write-Host ("  Historical CSV: {0} rows / {1} unique / {2} qualifying" -f
    $historicalRows.Count, $historical.Count, $historicalQualifyingCount)
Write-Host ("  Current inventory: {0} rows / {1} unique / {2} qualifying" -f
    $currentRows.Count, $current.Count, $currentQualifyingCount)
Write-Host ("  In both: {0}; historical only: {1}; current only/new: {2}; newly qualifying: {3}" -f
    $bothCount, $historicalOnlyCount, $currentOnlyCount, $newlyQualifyingCount)
Write-Host ("  Comparison outputs: {0}" -f $outputPath)
