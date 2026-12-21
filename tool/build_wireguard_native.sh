#!/usr/bin/env sh
# Compiles Openfin's isolated userspace WireGuard + gVisor netstack Go library
# (packages/openfin_tunnel_wireguard/native/openfin_wg_netstack) into native
# C-ABI libraries (.so for Linux/Android, .dylib for macOS, .a for iOS).
#
# Usage:
#   ./tool/build_wireguard_native.sh [host|android|ios] [all|mobile|tv]
#
# For Android, builds armeabi-v7a (32-bit Amazon Fire TV sticks & budget TVs),
# arm64-v8a (64-bit Android phones & TVs), and x86_64 (emulators) once into a
# temporary staging folder and copies each .so into apps/openfin_mobile and/or
# apps/openfin_tv.

set -eu

TARGET="${1:-host}"
APP="${2:-all}"
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
WORKSPACE_ROOT="$(CDPATH= cd -- "${SCRIPT_DIR}/.." && pwd)"
NATIVE_SRC_DIR="${WORKSPACE_ROOT}/packages/openfin_tunnel_wireguard/native/openfin_wg_netstack"
MOBILE_ANDROID_JNI_ROOT="${WORKSPACE_ROOT}/apps/openfin_mobile/android/app/src/main/jniLibs"
TV_ANDROID_JNI_ROOT="${WORKSPACE_ROOT}/apps/openfin_tv/android/app/src/main/jniLibs"
IOS_LIB_DIR="${WORKSPACE_ROOT}/apps/openfin_mobile/ios/Runner/Frameworks"

if ! command -v go >/dev/null 2>&1; then
  echo "Error: Go toolchain ('go') not found on PATH. Install Go 1.23+ to compile openfin_wg_netstack." >&2
  exit 1
fi

cd "${NATIVE_SRC_DIR}"

case "${TARGET}" in
  host)
    HOST_OS="$(uname -s)"
    case "${HOST_OS}" in
      Darwin)
        OUT_DIR="${NATIVE_SRC_DIR}/prebuilt/macos"
        mkdir -p "${OUT_DIR}"
        CGO_ENABLED=1 go build -trimpath -ldflags="-s -w" -buildmode=c-shared \
          -o "${OUT_DIR}/libopenfin_wg_netstack.dylib" .
        echo "Built ${OUT_DIR}/libopenfin_wg_netstack.dylib"
        ;;
      Linux)
        OUT_DIR="${NATIVE_SRC_DIR}/prebuilt/linux"
        mkdir -p "${OUT_DIR}"
        CGO_ENABLED=1 go build -trimpath -ldflags="-s -w" -buildmode=c-shared \
          -o "${OUT_DIR}/libopenfin_wg_netstack.so" .
        echo "Built ${OUT_DIR}/libopenfin_wg_netstack.so"
        ;;
      *)
        echo "Unsupported POSIX host '${HOST_OS}'. Use tool/build_wireguard_native.ps1 on Windows." >&2
        exit 1
        ;;
    esac
    ;;
  android)
    if [ -z "${ANDROID_NDK_HOME:-}" ]; then
      echo "Error: ANDROID_NDK_HOME must be set to cross-compile for Android." >&2
      exit 1
    fi
    case "${APP}" in
      all|mobile|tv) ;;
      *)
        echo "Unknown Android app target '${APP}'. Expected: all | mobile | tv" >&2
        exit 1
        ;;
    esac

    HOST_TAG="linux-x86_64"
    if [ "$(uname -s)" = "Darwin" ]; then
      HOST_TAG="darwin-x86_64"
    fi
    TOOLCHAIN_BIN="${ANDROID_NDK_HOME}/toolchains/llvm/prebuilt/${HOST_TAG}/bin"

    # WHY: Compile each Android ABI once into a temporary staging folder and
    # copy the bit-identical .so into openfin_mobile and/or openfin_tv.
    # WHY armeabi-v7a (GOARCH=arm GOARM=7 armv7a-linux-androideabi24-clang):
    # 32-bit Amazon Fire TV sticks (Fire OS 7+ / API 28+) require ARMv7a native
    # libraries.
    STAGING_DIR="$(mktemp -d)"
    trap 'rm -rf "${STAGING_DIR}"' EXIT

    mkdir -p "${STAGING_DIR}/armeabi-v7a" "${STAGING_DIR}/arm64-v8a" "${STAGING_DIR}/x86_64"

    echo "Building Android (armeabi-v7a)..."
    CGO_ENABLED=1 GOOS=android GOARCH=arm GOARM=7 \
      CC="${TOOLCHAIN_BIN}/armv7a-linux-androideabi24-clang" \
      go build -trimpath -ldflags="-s -w" -buildmode=c-shared \
      -o "${STAGING_DIR}/armeabi-v7a/libopenfin_wg_netstack.so" .

    echo "Building Android (arm64-v8a)..."
    CGO_ENABLED=1 GOOS=android GOARCH=arm64 \
      CC="${TOOLCHAIN_BIN}/aarch64-linux-android24-clang" \
      go build -trimpath -ldflags="-s -w" -buildmode=c-shared \
      -o "${STAGING_DIR}/arm64-v8a/libopenfin_wg_netstack.so" .

    echo "Building Android (x86_64)..."
    CGO_ENABLED=1 GOOS=android GOARCH=amd64 \
      CC="${TOOLCHAIN_BIN}/x86_64-linux-android24-clang" \
      go build -trimpath -ldflags="-s -w" -buildmode=c-shared \
      -o "${STAGING_DIR}/x86_64/libopenfin_wg_netstack.so" .

    copy_to_app() {
      DEST_ROOT="$1"
      for ABI in armeabi-v7a arm64-v8a x86_64; do
        mkdir -p "${DEST_ROOT}/${ABI}"
        cp -f "${STAGING_DIR}/${ABI}/libopenfin_wg_netstack.so" \
          "${DEST_ROOT}/${ABI}/libopenfin_wg_netstack.so"
      done
    }

    if [ "${APP}" = "all" ] || [ "${APP}" = "mobile" ]; then
      copy_to_app "${MOBILE_ANDROID_JNI_ROOT}"
    fi
    if [ "${APP}" = "all" ] || [ "${APP}" = "tv" ]; then
      copy_to_app "${TV_ANDROID_JNI_ROOT}"
    fi

    echo "Built Android libopenfin_wg_netstack.so (armeabi-v7a, arm64-v8a, x86_64) for app target '${APP}'."
    ;;
  ios)
    mkdir -p "${IOS_LIB_DIR}"
    SDK_PATH="$(xcrun --sdk iphoneos --show-sdk-path)"
    CC_BIN="$(xcrun --sdk iphoneos --find clang)"
    CGO_ENABLED=1 GOOS=ios GOARCH=arm64 CC="${CC_BIN} -isysroot ${SDK_PATH} -arch arm64" \
      go build -trimpath -ldflags="-s -w" -buildmode=c-archive \
      -o "${IOS_LIB_DIR}/libopenfin_wg_netstack.a" .
    echo "Built iOS static archive ${IOS_LIB_DIR}/libopenfin_wg_netstack.a"
    ;;
  *)
    echo "Unknown target '${TARGET}'. Expected: host | android | ios" >&2
    exit 1
    ;;
esac
