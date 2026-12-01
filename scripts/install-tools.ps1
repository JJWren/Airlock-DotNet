<#
.SYNOPSIS
    Installs Syft v1.57.2 into the repository's bin folder (IR-25).

.DESCRIPTION
    Downloads the release for this machine's system and architecture from Syft's GitHub releases over HTTPS, compares
    its SHA-256 checksum with the one this script carries and with the release's checksums file before anything is
    extracted, and moves the binary into bin/. Does nothing when bin/ already holds v1.57.2, and stops with a message on
    any failure. Runs on Windows PowerShell 5.1 and on PowerShell 7.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$version = '1.57.2'
$releases = 'https://github.com/anchore/syft/releases/download'
$bin = Join-Path (Split-Path -Parent $PSScriptRoot) 'bin'

function Stop-Install([string] $Message) {
    throw "install-tools: $Message"
}

# Windows PowerShell 5.1 has no $IsWindows; it runs only on Windows.
if ($PSVersionTable.PSVersion.Major -lt 6 -or $IsWindows) {
    $os = 'windows'
} elseif ($IsMacOS) {
    $os = 'darwin'
} else {
    $os = 'linux'
}

switch ([System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()) {
    'X64' { $arch = 'amd64' }
    'Arm64' { $arch = 'arm64' }
    default {
        [Console]::Error.WriteLine("install-tools: unsupported architecture: $_")
        exit 1
    }
}

$extension = if ($os -eq 'windows') { 'zip' } else { 'tar.gz' }
$binary = if ($os -eq 'windows') { 'syft.exe' } else { 'syft' }
$target = Join-Path $bin $binary

# Nothing to do when bin/ already holds this version.
if (Test-Path -LiteralPath $target) {
    try {
        $current = & $target version | ForEach-Object { if ($_ -match '^Version:\s*(\S+)') { $Matches[1] } }
    } catch {
        $current = $null
    }

    if ($current -eq $version) {
        Write-Host "Syft $version is already in $bin"
        exit 0
    }
}

# Windows PowerShell 5.1 may not offer TLS 1.2 by default; the progress bar slows its downloads badly.
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$ProgressPreference = 'SilentlyContinue'

$archive = "syft_${version}_${os}_${arch}.$extension"
$checksums = "syft_${version}_checksums.txt"

# The SHA-256 of each archive this script can fetch, from Syft v1.57.2's checksums file. A download must match it as well
# as the release's own checksums file, so a replaced release asset stops the script (DR-04, U6-NFR-01).
$pinned = @{
    'syft_1.57.2_darwin_amd64.tar.gz' = '73c6100bc43fbcc1c99aed3428d859c6289c4076be7e296dde7e427324c15908'
    'syft_1.57.2_darwin_arm64.tar.gz' = '38afbcc03a9d9afac2d7572432fd2c435e051e03930582ea90f4710ffb515224'
    'syft_1.57.2_linux_amd64.tar.gz' = 'ad92bd3ec1b94a3df01d4d0aec199afa9c42b72e86da436ff5f837914d32706b'
    'syft_1.57.2_linux_arm64.tar.gz' = '8efe605309c98798e1ee0cffdcf8c05ca26819b4cd44c0b03650f1e963e9bdb6'
    'syft_1.57.2_windows_amd64.zip' = '0a10e03ffd124c304fd7e7491262dba2e5f68eb12378b106d7525146675b2e3a'
    'syft_1.57.2_windows_arm64.zip' = '7f3cace29c2a7d2478de834aaa42663b8dbf82c9e8abc6a0917b437584ea54e1'
}

if (-not $pinned.ContainsKey($archive)) {
    [Console]::Error.WriteLine("install-tools: this script carries no checksum for $archive")
    exit 1
}

$work = Join-Path ([IO.Path]::GetTempPath()) ('airlock-syft-' + [Guid]::NewGuid().ToString('N'))
$failed = $false
New-Item -ItemType Directory -Path $work | Out-Null
try {
    $archivePath = Join-Path $work $archive
    $checksumsPath = Join-Path $work $checksums
    Invoke-WebRequest -UseBasicParsing -Uri "$releases/v$version/$archive" -OutFile $archivePath
    Invoke-WebRequest -UseBasicParsing -Uri "$releases/v$version/$checksums" -OutFile $checksumsPath

    # The checksums are compared before anything is extracted.
    $actual = (Get-FileHash -Algorithm SHA256 -LiteralPath $archivePath).Hash.ToLowerInvariant()
    if ($actual -ne $pinned[$archive]) {
        Stop-Install "the checksum of $archive does not match the one this script carries"
    }

    $expected = $null
    foreach ($line in Get-Content -LiteralPath $checksumsPath) {
        $parts = $line -split '\s+'
        if ($parts.Count -ge 2 -and $parts[1].TrimStart('*') -eq $archive) {
            $expected = $parts[0].ToLowerInvariant()
        }
    }

    if (-not $expected) {
        Stop-Install "$checksums does not list $archive"
    }

    if ($actual -ne $expected) {
        Stop-Install "the checksum of $archive does not match the release's"
    }

    $extracted = Join-Path $work 'extracted'
    New-Item -ItemType Directory -Path $extracted | Out-Null
    if ($extension -eq 'zip') {
        Expand-Archive -LiteralPath $archivePath -DestinationPath $extracted
    } else {
        & tar -xzf $archivePath -C $extracted $binary
        if ($LASTEXITCODE -ne 0) {
            Stop-Install "could not extract $binary from $archive"
        }
    }

    New-Item -ItemType Directory -Force -Path $bin | Out-Null
    Move-Item -Force -LiteralPath (Join-Path $extracted $binary) -Destination $target
    if ($os -ne 'windows') {
        & chmod +x $target
    }

    Write-Host "Installed Syft $version in $bin"
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    $failed = $true
} finally {
    Remove-Item -Recurse -Force -LiteralPath $work -ErrorAction SilentlyContinue
}

if ($failed) {
    exit 1
}
