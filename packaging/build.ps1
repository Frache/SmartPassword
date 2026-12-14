<#
.SYNOPSIS
  Builds every SmartPassword download for one version into .\artifacts:

    SmartPassword.exe                portable single-file exe (also what the built-in updater downloads)
    SmartPassword.exe.sha256         its SHA-256, checked by the updater
    SmartPassword-Setup-<ver>.exe    per-user installer (Inno Setup)
    SmartPassword-<ver>.msix         Microsoft Store package, unsigned: upload it in Partner Center,
                                     where the Store signs it

.EXAMPLE
  .\packaging\build.ps1 -Version 1.2.3

.NOTES
  Needs the .NET 10 SDK and Inno Setup 6 (winget install JRSoftware.InnoSetup).
  MakeAppx.exe is taken from the Windows SDK when installed; otherwise the script fetches Microsoft's
  NuGet package Microsoft.Windows.SDK.BuildTools into .\.tools once.
  Runs in Windows PowerShell 5.1 and PowerShell 7.
#>
param(
    [Parameter(Mandatory)] [ValidatePattern('^\d+\.\d+\.\d+$')] [string] $Version,
    [switch] $SkipInstaller,
    [switch] $SkipMsix
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$publish = Join-Path $root 'publish'
$artifacts = Join-Path $root 'artifacts'

function Invoke-Native([string] $exe, [string[]] $arguments) {
    & $exe @arguments
    if ($LASTEXITCODE -ne 0) { throw "$([IO.Path]::GetFileName($exe)) failed with exit code $LASTEXITCODE" }
}

function Find-InnoSetup {
    $candidates = @(
        (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
        (Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe')
    )
    $found = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $found) {
        $cmd = Get-Command ISCC.exe -ErrorAction SilentlyContinue
        if ($cmd) { $found = $cmd.Source }
    }
    if (-not $found) { throw 'Inno Setup 6 was not found. Install it with: winget install JRSoftware.InnoSetup' }
    return $found
}

function Find-MakeAppx {
    $kits = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\bin'
    if (Test-Path $kits) {
        $found = Get-ChildItem $kits -Directory | Where-Object { $_.Name -match '^10\.' } | Sort-Object { [version]$_.Name } -Descending |
            ForEach-Object { Join-Path $_.FullName 'x64\makeappx.exe' } | Where-Object { Test-Path $_ } | Select-Object -First 1
        if ($found) { return $found }
    }

    # No Windows SDK: use Microsoft's NuGet package that ships the same tool.
    $toolsDir = Join-Path $root '.tools\sdk-buildtools'
    $cached = Get-ChildItem $toolsDir -Recurse -Filter makeappx.exe -ErrorAction SilentlyContinue | Where-Object { $_.FullName -match '\\x64\\' } | Select-Object -First 1
    if (-not $cached) {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $index = Invoke-RestMethod 'https://api.nuget.org/v3-flatcontainer/microsoft.windows.sdk.buildtools/index.json' -UseBasicParsing
        $packageVersion = $index.versions | Where-Object { $_ -match '^10\.0\.\d+\.\d+$' } | Select-Object -Last 1
        Write-Host "Windows SDK not found; fetching Microsoft.Windows.SDK.BuildTools $packageVersion from nuget.org"
        New-Item -ItemType Directory -Force $toolsDir | Out-Null
        $nupkg = Join-Path $toolsDir 'buildtools.zip'
        Invoke-WebRequest "https://api.nuget.org/v3-flatcontainer/microsoft.windows.sdk.buildtools/$packageVersion/microsoft.windows.sdk.buildtools.$packageVersion.nupkg" -OutFile $nupkg -UseBasicParsing
        Expand-Archive $nupkg -DestinationPath $toolsDir -Force
        Remove-Item $nupkg
        $cached = Get-ChildItem $toolsDir -Recurse -Filter makeappx.exe | Where-Object { $_.FullName -match '\\x64\\' } | Select-Object -First 1
    }
    if (-not $cached) { throw 'makeappx.exe was not found in the Windows SDK or the NuGet package.' }
    return $cached.FullName
}

New-Item -ItemType Directory -Force $artifacts | Out-Null

# 1. Portable single-file exe: the base for all three downloads.
Write-Host "== Publishing SmartPassword $Version"
if (Test-Path $publish) { Remove-Item $publish -Recurse -Force }
Invoke-Native 'dotnet' @('publish', (Join-Path $root 'src\SmartPassword.App'), '-c', 'Release', '-r', 'win-x64', '--self-contained',
    '-p:PublishSingleFile=true', '-p:IncludeNativeLibrariesForSelfExtract=true', "-p:Version=$Version", '-o', $publish)
$exe = Join-Path $publish 'SmartPassword.exe'
Copy-Item $exe $artifacts -Force

$hash = (Get-FileHash $exe -Algorithm SHA256).Hash.ToLowerInvariant()
[IO.File]::WriteAllText((Join-Path $artifacts 'SmartPassword.exe.sha256'), "$hash  SmartPassword.exe", [Text.Encoding]::ASCII)
Write-Host "SHA-256: $hash"

# 2. Installer.
if (-not $SkipInstaller) {
    Write-Host '== Building installer'
    $iscc = Find-InnoSetup
    Invoke-Native $iscc @('/Q', "/DAppVersion=$Version", "/DSourceExe=$exe", "/DOutputDir=$artifacts",
        (Join-Path $PSScriptRoot 'installer\SmartPassword.iss'))
}

# 3. Microsoft Store package.
if (-not $SkipMsix) {
    Write-Host '== Building MSIX'
    $msixSource = Join-Path $PSScriptRoot 'msix'
    $identity = Get-Content (Join-Path $msixSource 'store-identity.json') -Raw | ConvertFrom-Json
    if ($identity.IdentityName -match 'PLACEHOLDER') {
        Write-Warning 'store-identity.json still holds placeholders. The package builds, but Partner Center will reject it.'
    }

    $layout = Join-Path $artifacts 'msix-layout'
    if (Test-Path $layout) { Remove-Item $layout -Recurse -Force }
    New-Item -ItemType Directory -Force $layout | Out-Null
    Copy-Item $exe $layout
    Copy-Item (Join-Path $msixSource 'Assets') $layout -Recurse

    $manifest = (Get-Content (Join-Path $msixSource 'AppxManifest.xml') -Raw).
        Replace('$IdentityName$', [Security.SecurityElement]::Escape($identity.IdentityName)).
        Replace('$Publisher$', [Security.SecurityElement]::Escape($identity.Publisher)).
        Replace('$PublisherDisplayName$', [Security.SecurityElement]::Escape($identity.PublisherDisplayName)).
        Replace('$Version$', "$Version.0")
    [IO.File]::WriteAllText((Join-Path $layout 'AppxManifest.xml'), $manifest, (New-Object Text.UTF8Encoding $false))

    $makeappx = Find-MakeAppx
    $msix = Join-Path $artifacts "SmartPassword-$Version.msix"
    Invoke-Native $makeappx @('pack', '/d', $layout, '/p', $msix, '/o')
    Remove-Item $layout -Recurse -Force
}

Write-Host "== Done. Files in ${artifacts}:"
Get-ChildItem $artifacts -File | ForEach-Object { '  {0,-36} {1,8:N1} MB' -f $_.Name, ($_.Length / 1MB) }
