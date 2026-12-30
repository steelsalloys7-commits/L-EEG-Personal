#!/usr/bin/env bash
# Android dev/debug/test runner. Touches only this Gradle project (:app);
# no Rust/Node/Termux or other-repo tooling is invoked.
# Usage: scripts/android_dev.sh [check|build|test|lint|all|verify|install]   (default: all)
set -Eeuo pipefail
cd "$(dirname "$0")/.."

SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
if [[ -z "$SDK" && -f local.properties ]]; then
  SDK="$(sed -n 's/^sdk.dir=//p' local.properties)"
fi
[[ -n "$SDK" && -d "$SDK" ]] || { echo "Set ANDROID_HOME or sdk.dir in local.properties" >&2; exit 1; }
export ANDROID_HOME="$SDK"

# build.gradle.kts requires ./debug.keystore (git-ignored); create it if missing.
if [[ ! -f debug.keystore ]]; then
  keytool -genkeypair -keystore debug.keystore -storepass android -keypass android \
    -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Android Debug,O=Android,C=US" >/dev/null
fi

G=(./gradlew --console=plain -q)
APK_DIR=app/build/outputs/apk/offline/debug
MANIFEST="$APK_DIR/SHA256SUMS"

apksigner() {
  local bt; bt="$(ls -d "$SDK"/build-tools/*/ 2>/dev/null | sort -V | tail -1)"
  "${bt}apksigner" "$@"
}

# Record APK digests right after a build so later steps can detect tampering.
seal() { (cd "$APK_DIR" && sha256sum -- *.apk > SHA256SUMS); }

# Check digests, APK signature scheme, and that the signer is our debug keystore.
verify() {
  [[ -f "$MANIFEST" ]] || { echo "No manifest; run build first" >&2; exit 1; }
  (cd "$APK_DIR" && sha256sum -c SHA256SUMS)
  local want have apk
  want="$(keytool -list -keystore debug.keystore -storepass android -alias androiddebugkey \
    | sed -n 's/.*SHA-256): *//p' | tr -d ':' | tr 'A-F' 'a-f')"
  for apk in "$APK_DIR"/*.apk; do
    apksigner verify --min-sdk-version 24 "$apk"
    have="$(apksigner verify --print-certs "$apk" | sed -n 's/.*certificate SHA-256 digest: *//p' | head -1)"
    [[ "$have" == "$want" ]] || { echo "Signer mismatch: $apk" >&2; exit 1; }
  done
  echo "verify OK"
}

# Install only a verified APK matching the device's primary ABI (universal fallback).
install_apk() {
  verify
  local abi apk
  abi="$(adb shell getprop ro.product.cpu.abi | tr -d '\r')"
  apk="$(ls "$APK_DIR"/*"$abi"*-debug.apk 2>/dev/null | head -1 || true)"
  [[ -n "$apk" ]] || apk="$(ls "$APK_DIR"/*universal*.apk 2>/dev/null | head -1 || true)"
  [[ -n "$apk" ]] || { echo "No APK matches ABI '$abi' and no universal APK found in $APK_DIR" >&2; exit 1; }
  adb install -r "$apk"
}

if ! grep -q '^distributionSha256Sum=' gradle/wrapper/gradle-wrapper.properties; then
  echo "warn: gradle-wrapper.properties has no distributionSha256Sum (unpinned Gradle download)" >&2
fi
case "${1:-all}" in
  check) java -version; "${G[@]}" :app:tasks --group=build >/dev/null && echo "gradle config OK" ;;
  build) "${G[@]}" :app:assembleOfflineDebug; seal; ls -1 "$APK_DIR"/*.apk ;;
  verify) verify ;;
  install) install_apk ;;
  test)  "${G[@]}" :app:testOfflineDebugUnitTest ;;
  lint)  "${G[@]}" :app:lintOfflineDebug ;;
  all)   "${G[@]}" :app:testOfflineDebugUnitTest :app:assembleOfflineDebug; seal; verify ;;
  *) echo "usage: $0 [check|build|test|lint|all|verify|install]" >&2; exit 2 ;;
esac
