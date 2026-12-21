# Openfin — Full Application Build & Device Deployment Guide

Building a complete, production-capable Openfin mobile binary requires **two distinct build stages**:

1. **Native Userspace WireGuard C-ABI Engine** (`packages/openfin_tunnel_wireguard/native/openfin_wg_netstack`) compiled via Go + NDK/Xcode.
2. **Flutter Application Binary** (`apps/openfin_mobile`) packaging the Dart/Flutter app together with the compiled WireGuard native libraries.

> [!IMPORTANT]
> **Fresh clones & Git worktrees (`../openfin-worktrees/<slug>`):** Compiled WireGuard binaries (`libopenfin_wg_netstack.so`, `libopenfin_wg_netstack.a`, `openfin_wg_netstack.dll`, `libopenfin_wg_netstack.dylib`) are intentionally excluded by `.gitignore`.
> If you run `flutter build` or `flutter run` without compiling the native library first, the app will launch cleanly but **WireGuard VPN transport will report that it is not built for the current platform**. Always rebuild the native library in every new worktree or after any edit under `packages/openfin_tunnel_wireguard/native/`.

---

## 1. Prerequisites

| Tool | Required For | Notes |
| :--- | :--- | :--- |
| **Flutter SDK & Dart SDK (`^3.10.0`)** | All builds | Verify with `flutter --version` |
| **Melos** | Monorepo bootstrap & checks | Installed via root `pubspec.yaml` (`melos bootstrap`) |
| **Go (`1.23+`)** | WireGuard native library (`openfin_wg_netstack`) | On Windows, often installed in `C:\Program Files\Go\bin` (ensure it is on `PATH`) |
| **Android SDK & Android NDK** | Android `.so` cross-compilation & APK | Set `ANDROID_NDK_HOME` (e.g., `%LOCALAPPDATA%\Android\Sdk\ndk\<version>` on Windows) |
| **`adb`** (Android Platform Tools) | Installing & launching on physical devices / emulators | Verify with `adb devices -l` |
| **Xcode & Command Line Tools** | iOS `.a` archive & IPA/device builds | macOS only |

---

## 2. Step 1 — Bootstrap Workspace & Localization

Run from the **repository or feature worktree root**:

```bash
melos bootstrap
```

If any `.arb` translation file was modified and generated localization files are out of date, regenerate them in the affected package(s) (`apps/openfin_mobile`, `packages/features/feature_*`):

```bash
flutter gen-l10n
```

---

## 3. Step 2 — Build Native WireGuard Libraries (Mandatory for Full Builds)

Openfin's isolated userspace WireGuard + gVisor netstack + LAN Cast Relay engine (`ADR-0013`, `ADR-0015`) is compiled via the helper scripts in `tool/`:

### Android (`arm64-v8a` + `x86_64`)

Outputs:
- `apps/openfin_mobile/android/app/src/main/jniLibs/arm64-v8a/libopenfin_wg_netstack.so`
- `apps/openfin_mobile/android/app/src/main/jniLibs/x86_64/libopenfin_wg_netstack.so`

**Windows (PowerShell):**

```powershell
# Ensure Go is on PATH if not already present in the current shell
if (-not (Get-Command go -ErrorAction SilentlyContinue) -and (Test-Path "C:\Program Files\Go\bin\go.exe")) {
    $env:PATH = "C:\Program Files\Go\bin;$env:PATH"
}

# Point ANDROID_NDK_HOME to an installed NDK version
$NdkRoot = Join-Path $env:LOCALAPPDATA "Android\Sdk\ndk"
$LatestNdk = Get-ChildItem $NdkRoot -Directory | Sort-Object Name -Descending | Select-Object -First 1
$env:ANDROID_NDK_HOME = $LatestNdk.FullName

powershell -ExecutionPolicy Bypass -File tool\build_wireguard_native.ps1 -Target android
```

**macOS / Linux:**

```bash
export ANDROID_NDK_HOME="${ANDROID_HOME}/ndk/<version>"
./tool/build_wireguard_native.sh android
```

### iOS (`arm64`, macOS only)

Output: `apps/openfin_mobile/ios/Runner/Frameworks/libopenfin_wg_netstack.a`

```bash
./tool/build_wireguard_native.sh ios
```

### Desktop / Host Testing (`windows-x64`, `macos`, `linux`)

**Windows (PowerShell):**

```powershell
powershell -ExecutionPolicy Bypass -File tool\build_wireguard_native.ps1 -Target host
```

**macOS / Linux:**

```bash
./tool/build_wireguard_native.sh host
```

---

## 4. Step 3 — Build & Deploy `apps/openfin_mobile`

Verify that the native `.so` files exist before packaging Android:

```powershell
Test-Path apps\openfin_mobile\android\app\src\main\jniLibs\arm64-v8a\libopenfin_wg_netstack.so
```

### Android — Fast Single-ABI Release APK (`arm64-v8a`, Recommended for Modern Phones)

> Note: `apps/openfin_mobile/android/app/build.gradle.kts` signs `release` builds with the local debug keystore during development, so release APKs can be installed seamlessly over debug or previous release builds via `adb install -r` with full AOT performance.

```powershell
Set-Location apps\openfin_mobile
flutter build apk --release --target-platform android-arm64
```

Output: `apps/openfin_mobile/build/app/outputs/flutter-apk/app-release.apk`

### Android — Split APKs (All ABIs for Distribution)

```bash
cd apps/openfin_mobile
flutter build apk --release --split-per-abi
```

### Android — Install & Launch on a Physical Device via `adb`

```powershell
# 1. Identify your device serial (ignore offline emulators)
adb devices -l

# 2. Install/replace APK on the target device
adb -s <DEVICE_SERIAL> install -r apps\openfin_mobile\build\app\outputs\flutter-apk\app-release.apk

# 3. Restart and launch Openfin cleanly
adb -s <DEVICE_SERIAL> shell am force-stop com.openfin.openfin_mobile
adb -s <DEVICE_SERIAL> shell monkey -p com.openfin.openfin_mobile -c android.intent.category.LAUNCHER 1
```

### iOS (macOS only)

```bash
cd apps/openfin_mobile
flutter build ios --release
```

---

## 5. Quick Troubleshooting

| Symptom | Cause | Fix |
| :--- | :--- | :--- |
| WireGuard reports *"not built for this platform"* / missing native library at runtime | `libopenfin_wg_netstack.so` (or `.a`) was not compiled in the active clone/worktree before `flutter build` | Run `tool/build_wireguard_native.{ps1,sh}` for the target platform, confirm the `.so`/`.a` file exists under `apps/openfin_mobile/...`, and rebuild the Flutter binary. |
| `Go toolchain (go) was not found on PATH` on Windows | Go is installed in `C:\Program Files\Go\bin` but absent from the non-interactive shell's `PATH` | Prepend `C:\Program Files\Go\bin` to `$env:PATH` before running `tool\build_wireguard_native.ps1`. |
| `ANDROID_NDK_HOME environment variable is required` | `ANDROID_NDK_HOME` is unset | Point `ANDROID_NDK_HOME` to a version directory inside `%LOCALAPPDATA%\Android\Sdk\ndk\` (Windows) or `$ANDROID_HOME/ndk/` (macOS/Linux). |
| WireGuard connects, but LAN Cast Relay fails with unsupported symbol | Stale prebuilt `libopenfin_wg_netstack.so` copied from an older commit | Re-run `tool/build_wireguard_native.{ps1,sh}` from the target worktree rather than copying old binaries from another checkout. |
