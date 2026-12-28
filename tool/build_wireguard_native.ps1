<#
.SYNOPSIS
    Compiles Openfin's isolated userspace WireGuard + gVisor netstack Go library
    (packages/openfin_tunnel_wireguard/native/openfin_wg_netstack) into native
    C-ABI shared libraries (.dll on Windows, .so for Android NDK when configured).

.DESCRIPTION
    Per ADR-0013 and ADR-0016, Openfin embeds official wireguard-go paired with
    gVisor netstack in application userspace so WireGuard requires zero OS VPN
    permission prompts, zero Apple NEPacketTunnelProvider entitlements, and zero
    Windows Wintun drivers.

    For Android, this script compiles all three target ABIs once
    (armeabi-v7a for 32-bit Amazon Fire TV sticks & budget TVs, arm64-v8a for
    64-bit phones/TVs, and x86_64 for emulators) and copies the resulting
    libopenfin_wg_netstack.so binaries into apps/openfin_mobile and/or
    apps/openfin_tv according to -App.

.PARAMETER Target
    Target platform to build: 'host' (default Windows amd64 DLL) or 'android'.

.PARAMETER App
    Android application target(s) to populate when -Target android is used:
    'all' (default — both openfin_mobile and openfin_tv), 'mobile', or 'tv'.
#>
param(
    [ValidateSet('host', 'android')]
    [string]$Target = 'host',

    [ValidateSet('all', 'mobile', 'tv')]
    [string]$App = 'all'
)

$ErrorActionPreference = 'Stop'

$WorkspaceRoot = Split-Path -Parent $PSScriptRoot
$NativeSourceDir = Join-Path $WorkspaceRoot 'packages\openfin_tunnel_wireguard\native\openfin_wg_netstack'
$HostOutputDir = Join-Path $NativeSourceDir 'prebuilt\windows-x64'
$MobileAndroidJniRoot = Join-Path $WorkspaceRoot 'apps\openfin_mobile\android\app\src\main\jniLibs'
$TvAndroidJniRoot = Join-Path $WorkspaceRoot 'apps\openfin_tv\android\app\src\main\jniLibs'

if (-not (Get-Command 'go' -ErrorAction SilentlyContinue)) {
    Write-Error 'Go toolchain (`go`) was not found on PATH. Install Go 1.23+ (and a C compiler such as MinGW-w64 / LLVM-MinGW for CGO) to compile openfin_wg_netstack.'
    exit 1
}

Push-Location $NativeSourceDir
try {
    if ($Target -eq 'host') {
        New-Item -ItemType Directory -Force -Path $HostOutputDir | Out-Null
        $DllOutput = Join-Path $HostOutputDir 'openfin_wg_netstack.dll'
        $env:CGO_ENABLED = '1'
        $env:GOOS = 'windows'
        $env:GOARCH = 'amd64'
        Remove-Item Env:GOARM -ErrorAction SilentlyContinue
        Write-Host "Building userspace WireGuard netstack DLL -> $DllOutput"
        go build -trimpath -ldflags='-s -w' -buildmode=c-shared -o $DllOutput .
        if ($LASTEXITCODE -ne 0) {
            exit $LASTEXITCODE
        }
        Write-Host 'Successfully built openfin_wg_netstack.dll'
    }
    elseif ($Target -eq 'android') {
        if (-not $env:ANDROID_NDK_HOME) {
            Write-Error 'ANDROID_NDK_HOME environment variable is required for Android cross-compilation.'
            exit 1
        }
        $PrebuiltHost = Join-Path $env:ANDROID_NDK_HOME 'toolchains\llvm\prebuilt\windows-x86_64\bin'

        $DestinationJniRoots = @()
        if ($App -eq 'all' -or $App -eq 'mobile') {
            $DestinationJniRoots += $MobileAndroidJniRoot
        }
        if ($App -eq 'all' -or $App -eq 'tv') {
            $DestinationJniRoots += $TvAndroidJniRoot
        }

        # WHY: Compile each Android ABI once into a temporary staging folder and
        # copy the resulting .so to every requested app shell (openfin_mobile
        # and openfin_tv). This avoids compiling Go/CGO twice and guarantees
        # bit-identical native WireGuard libraries across mobile and TV.
        #
        # WHY armeabi-v7a (GOARCH=arm, GOARM=7, armv7a-linux-androideabi24-clang):
        # 32-bit Amazon Fire TV sticks (Fire OS 7+ / API 28+) and entry-level
        # Android TV boxes execute 32-bit ARMv7a native binaries exclusively.
        $AndroidTargets = @(
            @{ Abi = 'armeabi-v7a'; GoArch = 'arm';   GoArm = '7'; Cc = 'armv7a-linux-androideabi24-clang.cmd' },
            @{ Abi = 'arm64-v8a';   GoArch = 'arm64'; GoArm = '';  Cc = 'aarch64-linux-android24-clang.cmd' },
            @{ Abi = 'x86_64';      GoArch = 'amd64'; GoArm = '';  Cc = 'x86_64-linux-android24-clang.cmd' }
        )

        $StagingRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("openfin_wg_android_" + [System.Guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Force -Path $StagingRoot | Out-Null
        try {
            foreach ($AbiSpec in $AndroidTargets) {
                $StagingAbiDir = Join-Path $StagingRoot $AbiSpec.Abi
                New-Item -ItemType Directory -Force -Path $StagingAbiDir | Out-Null
                $StagedSo = Join-Path $StagingAbiDir 'libopenfin_wg_netstack.so'

                $env:CGO_ENABLED = '1'
                $env:GOOS = 'android'
                $env:GOARCH = $AbiSpec.GoArch
                if ($AbiSpec.GoArm) {
                    $env:GOARM = $AbiSpec.GoArm
                } else {
                    Remove-Item Env:GOARM -ErrorAction SilentlyContinue
                }
                $env:CC = Join-Path $PrebuiltHost $AbiSpec.Cc

                Write-Host "Building Android ($($AbiSpec.Abi)) -> $StagedSo"
                go build -trimpath -ldflags='-s -w' -buildmode=c-shared -o $StagedSo .
                if ($LASTEXITCODE -ne 0) {
                    exit $LASTEXITCODE
                }

                foreach ($JniRoot in $DestinationJniRoots) {
                    $AbiDir = Join-Path $JniRoot $AbiSpec.Abi
                    New-Item -ItemType Directory -Force -Path $AbiDir | Out-Null
                    $DestSo = Join-Path $AbiDir 'libopenfin_wg_netstack.so'
                    Copy-Item -Force $StagedSo $DestSo
                    Write-Host "  Bundled -> $DestSo"
                }
            }
        }
        finally {
            Remove-Item Env:GOARM -ErrorAction SilentlyContinue
            if (Test-Path $StagingRoot) {
                Remove-Item -Recurse -Force $StagingRoot
            }
        }
        Write-Host "Successfully built Android libopenfin_wg_netstack.so (armeabi-v7a, arm64-v8a, x86_64) for app target '$App'."
    }
}
finally {
    Pop-Location
}
