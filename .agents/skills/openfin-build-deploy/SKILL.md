---
name: openfin-build-deploy
description: >-
  Guides full Openfin application builds and device deployment (Android via adb,
  iOS, or host desktop) from either the main workspace or a feature Git worktree,
  ensuring native WireGuard C-ABI libraries (openfin_wg_netstack) are compiled
  and bundled before running flutter build or flutter install. Use whenever the
  user asks to build, package, install, or deploy Openfin to a phone, emulator,
  or desktop target.
---

# Openfin Full Build & Device Deployment

Follow this procedure **every time** the user asks to build, package, or deploy Openfin (`apps/openfin_mobile`) — especially from a freshly created sibling Git worktree (`../openfin-worktrees/<slug>`).

---

## Mandatory Rule: Never Ship Without Native WireGuard Binaries

Compiled WireGuard + gVisor netstack + LAN Cast Relay binaries (`libopenfin_wg_netstack.so`, `libopenfin_wg_netstack.a`, `openfin_wg_netstack.dll`, `libopenfin_wg_netstack.dylib`) are **gitignored**.
Running `flutter build apk` or `flutter run` in a fresh worktree without compiling them first produces an APK where WireGuard VPN fails at runtime with *"not built for this platform"*.

**Never copy an older prebuilt `.so` from another checkout** unless you have verified that `packages/openfin_tunnel_wireguard/native/openfin_wg_netstack/` has identical commits; prefer compiling fresh in the target worktree (~30–40s).

---

## Step-by-Step Procedure

### Step 1 — Identify the Target Checkout Root
- Determine whether the user wants to deploy the **active feature worktree** (`../openfin-worktrees/<branch-slug>`) or the **main repository** (`playfin`).
- When deploying a feature just built in a worktree, always build from that feature worktree root.

### Step 2 — Ensure Monorepo Packages Are Bootstrapped
- If `.dart_tool/package_config.json` is missing in the target checkout, run `melos bootstrap` at the checkout root.

### Step 3 — Compile Native WireGuard Library for Target Platform

#### Android (`arm64-v8a` + `x86_64`) on Windows (PowerShell 5.1)
1. Locate Go (`go` on `PATH`, or fallback `C:\Program Files\Go\bin`).
2. Locate Android NDK (`$env:ANDROID_NDK_HOME`, or latest directory under `$env:LOCALAPPDATA\Android\Sdk\ndk\`).
3. Run the build script inside the target checkout:
   ```powershell
   $env:PATH = "C:\Program Files\Go\bin;$env:PATH"
   $env:ANDROID_NDK_HOME = "<path-to-ndk-version>"
   powershell -ExecutionPolicy Bypass -File <checkout-root>\tool\build_wireguard_native.ps1 -Target android
   ```
4. Verify outputs exist:
   - `<checkout-root>\apps\openfin_mobile\android\app\src\main\jniLibs\arm64-v8a\libopenfin_wg_netstack.so`
   - `<checkout-root>\apps\openfin_mobile\android\app\src\main\jniLibs\x86_64\libopenfin_wg_netstack.so`

#### Android / iOS / Host on macOS or Linux
```bash
ANDROID_NDK_HOME="<path-to-ndk>" ./tool/build_wireguard_native.sh android   # or ios | host
```

#### Windows Host (Desktop / FFI tests)
```powershell
powershell -ExecutionPolicy Bypass -File <checkout-root>\tool\build_wireguard_native.ps1 -Target host
```

### Step 4 — Build `apps/openfin_mobile`
- **For a connected modern Android phone (`arm64-v8a`):** build a fast single-ABI release APK (already signed with the local debug keystore in `apps/openfin_mobile/android/app/build.gradle.kts`, so it upgrades cleanly over debug or release builds):
  ```powershell
  Set-Location <checkout-root>\apps\openfin_mobile
  flutter build apk --release --target-platform android-arm64
  ```
- **For multi-ABI distribution:**
  ```powershell
  Set-Location <checkout-root>\apps\openfin_mobile
  flutter build apk --release --split-per-abi
  ```
- **For debug / hot-reload sessions:** only use `--debug` when the user specifically requests debugging/hot-reload.

### Step 5 — Install & Launch on Android via `adb`
1. List attached devices and pick the online target serial (ignoring any `offline` entries):
   ```powershell
   adb devices -l
   ```
   *(If multiple online physical devices are connected and the target is ambiguous, ask the user which serial/model to deploy to.)*
2. Install/upgrade the built APK and restart the app cleanly:
   ```powershell
   adb -s <SERIAL> install -r <checkout-root>\apps\openfin_mobile\build\app\outputs\flutter-apk\app-release.apk
   adb -s <SERIAL> shell am force-stop com.openfin.openfin_mobile
   adb -s <SERIAL> shell monkey -p com.openfin.openfin_mobile -c android.intent.category.LAUNCHER 1
   ```

### Step 6 — Verify Clean Git Status & Report
- Because `jniLibs/**/libopenfin_wg_netstack.*` and `build/` are `.gitignore`d, confirm `git status` remains clean if relevant.
- Report the built branch/checkout, confirmation that `libopenfin_wg_netstack.so` was compiled and bundled, the APK size, and the target device model + serial.

---

## Reference
See [docs/BUILD.md](../../../docs/BUILD.md) for the complete contributor build & troubleshooting guide.
