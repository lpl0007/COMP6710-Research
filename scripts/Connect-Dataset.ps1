[CmdletBinding()]
param(
    [string]$RemoteHost = $env:COMP6710_SSH_HOST,
    [string]$UserName = $env:COMP6710_SSH_USER,
    [string]$RemoteDatasetPath = $env:COMP6710_DATASET_PATH,
    [string]$LocalCache = $(if ($env:COMP6710_LOCAL_CACHE) { $env:COMP6710_LOCAL_CACHE } else { "$PSScriptRoot\..\research-repos" }),
    [string[]]$Repository,
    [switch]$InventoryOnly
)

$ErrorActionPreference = "Stop"
if (-not $RemoteHost -or -not $UserName -or -not $RemoteDatasetPath) {
    throw "Configure COMP6710_SSH_HOST, COMP6710_SSH_USER, and COMP6710_DATASET_PATH in the environment. SSH password or private-key access must be configured through the Windows OpenSSH client."
}

$target = "$UserName@$RemoteHost"
$sshArgs = @("-o", "BatchMode=yes", "-o", "ConnectTimeout=10")
New-Item -ItemType Directory -Force -Path $LocalCache | Out-Null

function Invoke-Ssh {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)
    & ssh @sshArgs $target @Arguments
    if ($LASTEXITCODE -ne 0) { throw "SSH command failed with exit code $LASTEXITCODE." }
}

Write-Host "Testing SSH access..."
Invoke-Ssh "test -r '$RemoteDatasetPath' && printf 'REMOTE_DATASET_OK\n'"

$inventoryCommand = "python3 - <<'PY'\nimport csv,json,os,sys\nroot=sys.argv[1]\nfor name in sorted(os.listdir(root)):\n p=os.path.join(root,name)\n if not os.path.isdir(p): continue\n total=ts=0\n for dp,dn,fn in os.walk(p):\n  dn[:]=[d for d in dn if d not in {'.git','node_modules','dist','build','out','coverage','.vscode-test'}]\n  for f in fn:\n   if f.startswith('.') or f.endswith('.d.ts'): continue\n   total+=1\n   if os.path.splitext(f)[1].lower() in {'.ts','.tsx','.mts','.cts'}: ts+=1\n print(json.dumps({'repository':name,'path':p,'size_bytes':sum(os.path.getsize(os.path.join(dp,f)) for dp,dn,fn in os.walk(p) for f in fn),'total_files':total,'typescript_files':ts,'typescript_percent':round(100*ts/total,2) if total else 0}))\nPY"
$quotedPath = $RemoteDatasetPath.Replace("'", "'\\''")
$remoteRows = Invoke-Ssh "python3 - <<'PY'\nimport json, os, sys\nroot='$quotedPath'\nfor name in sorted(os.listdir(root)):\n p=os.path.join(root,name)\n if not os.path.isdir(p): continue\n total=ts=size=0\n for dp,dn,fn in os.walk(p):\n  dn[:]=[d for d in dn if d not in {'.git','node_modules','dist','build','out','coverage','.vscode-test'}]\n  for f in fn:\n   if f.startswith('.') or f.endswith('.d.ts'): continue\n   fp=os.path.join(dp,f)\n   try: size+=os.path.getsize(fp)\n   except OSError: pass\n   total+=1\n   if os.path.splitext(f)[1].lower() in {'.ts','.tsx','.mts','.cts'}: ts+=1\n print(json.dumps({'repository':name,'path':p,'size_bytes':size,'total_files':total,'typescript_files':ts,'typescript_percent':round(100*ts/total,2) if total else 0}))\nPY"

$manifestPath = Join-Path $PSScriptRoot "..\dataset\dataset-manifest.jsonl"
New-Item -ItemType Directory -Force -Path (Split-Path $manifestPath) | Out-Null
$remoteRows | Set-Content -Encoding UTF8 $manifestPath
Write-Host "Remote inventory written to $manifestPath"

if ($InventoryOnly) { return }
if (-not $Repository) {
    Write-Warning "No Repository names supplied; use -Repository owner-repo to transfer only selected repositories."
    return
}

foreach ($name in $Repository) {
    $remote = "$RemoteDatasetPath/$name"
    $destination = Join-Path $LocalCache $name
    Write-Host "Transferring $name with resumable SCP..."
    New-Item -ItemType Directory -Force -Path $destination | Out-Null
    & scp @sshArgs -r -C "${target}:${remote}/." $destination
    if ($LASTEXITCODE -ne 0) { throw "SCP transfer failed for $name." }

    $hash = Get-FileHash -Algorithm SHA256 -Path (Get-ChildItem -Recurse -File $destination |
        ForEach-Object { $_.FullName })
}
