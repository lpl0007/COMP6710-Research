Set-StrictMode -Version 2

function ConvertTo-DatasetFullDirectoryPath {
    param([Parameter(Mandatory = $true)][string]$Path)

    $fullPath = [System.IO.Path]::GetFullPath($Path)
    $pathRoot = [System.IO.Path]::GetPathRoot($fullPath)
    if (-not [string]::Equals($fullPath, $pathRoot, [StringComparison]::OrdinalIgnoreCase)) {
        return $fullPath.TrimEnd(
            [System.IO.Path]::DirectorySeparatorChar,
            [System.IO.Path]::AltDirectorySeparatorChar
        )
    }
    return $fullPath
}

function Get-DatasetRelativePath {
    param(
        [Parameter(Mandatory = $true)][string]$Root,
        [Parameter(Mandatory = $true)][string]$Path
    )

    $normalizedRoot = ConvertTo-DatasetFullDirectoryPath -Path $Root
    $normalizedPath = [System.IO.Path]::GetFullPath($Path)
    if ([string]::Equals($normalizedRoot, $normalizedPath, [StringComparison]::OrdinalIgnoreCase)) {
        return "."
    }

    $prefix = $normalizedRoot
    if (-not $prefix.EndsWith([string][System.IO.Path]::DirectorySeparatorChar) -and
        -not $prefix.EndsWith([string][System.IO.Path]::AltDirectorySeparatorChar)) {
        $prefix += [System.IO.Path]::DirectorySeparatorChar
    }
    if (-not $normalizedPath.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Path is outside the dataset root: $Path"
    }
    return $normalizedPath.Substring($prefix.Length).Replace("\", "/")
}

function Test-DatasetPathIsInside {
    param(
        [Parameter(Mandatory = $true)][string]$Root,
        [Parameter(Mandatory = $true)][string]$Path
    )

    $normalizedRoot = ConvertTo-DatasetFullDirectoryPath -Path $Root
    $normalizedPath = ConvertTo-DatasetFullDirectoryPath -Path $Path
    $prefix = $normalizedRoot
    if (-not $prefix.EndsWith([string][System.IO.Path]::DirectorySeparatorChar) -and
        -not $prefix.EndsWith([string][System.IO.Path]::AltDirectorySeparatorChar)) {
        $prefix += [System.IO.Path]::DirectorySeparatorChar
    }
    return $normalizedPath.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) -or
        [string]::Equals($normalizedRoot, $normalizedPath, [StringComparison]::OrdinalIgnoreCase)
}

function Assert-DatasetOutputDirectory {
    param(
        [Parameter(Mandatory = $true)][string]$DatasetRoot,
        [Parameter(Mandatory = $true)][string]$OutputDirectory
    )

    $outputPath = ConvertTo-DatasetFullDirectoryPath -Path $OutputDirectory
    if (Test-DatasetPathIsInside -Root $DatasetRoot -Path $outputPath) {
        throw "OutputDirectory must be outside the original dataset root: $outputPath"
    }

    $candidate = $outputPath
    while (-not [string]::IsNullOrWhiteSpace($candidate)) {
        if ([System.IO.Directory]::Exists($candidate)) {
            $attributes = [System.IO.File]::GetAttributes($candidate)
            if (($attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw "OutputDirectory path contains a junction or symbolic link: $candidate"
            }
        }
        $parent = [System.IO.Path]::GetDirectoryName($candidate)
        if ([string]::IsNullOrWhiteSpace($parent) -or
            [string]::Equals($parent, $candidate, [StringComparison]::OrdinalIgnoreCase)) {
            break
        }
        $candidate = $parent
    }
}

function ConvertTo-DatasetCsvField {
    param([AllowNull()][object]$Value)
    $text = ""
    if ($null -ne $Value) {
        $text = [string]$Value
    }
    return '"' + $text.Replace('"', '""') + '"'
}

function Write-DatasetCsvRow {
    param(
        [Parameter(Mandatory = $true)][System.IO.StreamWriter]$Writer,
        [Parameter(Mandatory = $true)][string[]]$Columns,
        [Parameter(Mandatory = $true)][System.Collections.IDictionary]$Values
    )

    $fields = New-Object System.Collections.Generic.List[string]
    foreach ($column in $Columns) {
        $value = ""
        if ($Values.Contains($column)) {
            $value = $Values[$column]
        }
        $fields.Add((ConvertTo-DatasetCsvField -Value $value))
    }
    $Writer.WriteLine([string]::Join(",", $fields.ToArray()))
}

function New-DatasetAtomicCsv {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string[]]$Columns
    )

    $directory = [System.IO.Path]::GetDirectoryName([System.IO.Path]::GetFullPath($Path))
    if (-not [System.IO.Directory]::Exists($directory)) {
        [void][System.IO.Directory]::CreateDirectory($directory)
    }
    $temporaryPath = Join-Path $directory (".{0}.{1}.{2}.partial" -f
        [System.IO.Path]::GetFileName($Path), $PID, [Guid]::NewGuid().ToString("N"))
    $encoding = New-Object System.Text.UTF8Encoding($true)
    $writer = New-Object System.IO.StreamWriter($temporaryPath, $false, $encoding)
    $header = New-Object System.Collections.Generic.List[string]
    foreach ($column in $Columns) {
        $header.Add((ConvertTo-DatasetCsvField -Value $column))
    }
    $writer.WriteLine([string]::Join(",", $header.ToArray()))
    return @{
        Path = [System.IO.Path]::GetFullPath($Path)
        TemporaryPath = $temporaryPath
        Writer = $writer
        Columns = $Columns
    }
}

function New-DatasetAtomicText {
    param([Parameter(Mandatory = $true)][string]$Path)

    $directory = [System.IO.Path]::GetDirectoryName([System.IO.Path]::GetFullPath($Path))
    if (-not [System.IO.Directory]::Exists($directory)) {
        [void][System.IO.Directory]::CreateDirectory($directory)
    }
    $temporaryPath = Join-Path $directory (".{0}.{1}.{2}.partial" -f
        [System.IO.Path]::GetFileName($Path), $PID, [Guid]::NewGuid().ToString("N"))
    $encoding = New-Object System.Text.UTF8Encoding($true)
    $writer = New-Object System.IO.StreamWriter($temporaryPath, $false, $encoding)
    return @{
        Path = [System.IO.Path]::GetFullPath($Path)
        TemporaryPath = $temporaryPath
        Writer = $writer
    }
}

function Publish-DatasetAtomicFile {
    param(
        [Parameter(Mandatory = $true)][string]$TemporaryPath,
        [Parameter(Mandatory = $true)][string]$Path
    )

    if ([System.IO.File]::Exists($Path)) {
        $backupPath = "{0}.{1}.{2}.previous" -f $Path, $PID, [Guid]::NewGuid().ToString("N")
        [System.IO.File]::Replace($TemporaryPath, $Path, $backupPath)
        if ([System.IO.File]::Exists($backupPath)) {
            [System.IO.File]::Delete($backupPath)
        }
    }
    else {
        [System.IO.File]::Move($TemporaryPath, $Path)
    }
}

function Write-DatasetError {
    param(
        [Parameter(Mandatory = $true)][System.IO.StreamWriter]$ErrorWriter,
        [Parameter(Mandatory = $true)][System.IO.StreamWriter]$LogWriter,
        [Parameter(Mandatory = $true)][string]$RunId,
        [Parameter(Mandatory = $true)][string]$Operation,
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Message,
        [Parameter(Mandatory = $true)][string[]]$ErrorColumns
    )

    $record = [ordered]@{
        RunId = $RunId
        TimestampUtc = [DateTime]::UtcNow.ToString("o")
        Operation = $Operation
        Path = $Path
        Message = $Message
    }
    Write-DatasetCsvRow -Writer $ErrorWriter -Columns $ErrorColumns -Values $record
    $LogWriter.WriteLine(("{0} ERROR {1}: {2}" -f $record.TimestampUtc, $Path, $Message))
}

Export-ModuleMember -Function @(
    "ConvertTo-DatasetFullDirectoryPath",
    "Get-DatasetRelativePath",
    "Test-DatasetPathIsInside",
    "Assert-DatasetOutputDirectory",
    "ConvertTo-DatasetCsvField",
    "Write-DatasetCsvRow",
    "New-DatasetAtomicCsv",
    "New-DatasetAtomicText",
    "Publish-DatasetAtomicFile",
    "Write-DatasetError"
)
