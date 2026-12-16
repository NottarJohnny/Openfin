<#
.SYNOPSIS
    Compiles Openfin's isolated userspace WireGuard + gVisor netstack Go library
    (packages/openfin_tunnel_wireguard/native/openfin_wg_netstack) into native
    C-ABI shared libraries (.dll on Windows, .so for Android NDK when configured).

.DESCRIPTION
    Per ADR-0013, Openfin embeds official wireguard-go paired with gVisor netstack
    in application userspace so WireGuard requires zero OS VPN permission prompts,
    zero Apple NEPacketTunnelProvider entitlements, and zero Windows Wintun drivers.

.PARAMETER Target
    Target platform to build: 'host' (default Windows amd64 DLL) or 'android'.
#>
param(
    [ValidateSet('host', 'android')]
    [string]$Target = 'host'
)

$ErrorActionPreference = 'Stop'

$WorkspaceRoot = Split-Path -Parent $PSScriptRoot
$NativeSourceDir = Join-Path $WorkspaceRoot 'packages\openfin_tunnel_wireguard\native\openfin_wg_netstack'
$HostOutputDir = Join-Path $NativeSourceDir 'prebuilt\windows-x64'
$AndroidJniRoot = Join-Path $WorkspaceRoot 'apps\openfin_mobile\android\app\src\main\jniLibs'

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
        $AndroidTargets = @(
            @{ Abi = 'arm64-v8a'; GoArch = 'arm64'; Cc = 'aarch64-linux-android24-clang.cmd' },
            @{ Abi = 'x86_64';    GoArch = 'amd64'; Cc = 'x86_64-linux-android24-clang.cmd' }
        )
        foreach ($AbiSpec in $AndroidTargets) {
            $AbiDir = Join-Path $AndroidJniRoot $AbiSpec.Abi
            New-Item -ItemType Directory -Force -Path $AbiDir | Out-Null
            $SoOutput = Join-Path $AbiDir 'libopenfin_wg_netstack.so'
            $env:CGO_ENABLED = '1'
            $env:GOOS = 'android'
            $env:GOARCH = $AbiSpec.GoArch
            $env:CC = Join-Path $PrebuiltHost $AbiSpec.Cc
            Write-Host "Building Android ($($AbiSpec.Abi)) -> $SoOutput"
            go build -trimpath -ldflags='-s -w' -buildmode=c-shared -o $SoOutput .
            if ($LASTEXITCODE -ne 0) {
                exit $LASTEXITCODE
            }
            $GeneratedHeader = Join-Path $AbiDir 'libopenfin_wg_netstack.h'
            if (Test-Path $GeneratedHeader) {
                Remove-Item -Force $GeneratedHeader
            }
        }
        Write-Host 'Successfully built Android libopenfin_wg_netstack.so binaries.'
    }
}
finally {
    Pop-Location
}
