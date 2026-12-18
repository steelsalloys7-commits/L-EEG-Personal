#!/usr/bin/env bash
# Real verification runner. Exits non-zero if any executed check fails.
# Checks: shell syntax, JS syntax, server tests, offline asset integrity, Android manifest
# policy, and (with --android) Gradle unit tests. Writes SHA256SUMS.manifest on success.
# Usage: scripts/verify_and_package.sh [--android]
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$ROOT_DIR"
ANDROID=0
[[ "${1:-}" == "--android" ]] && ANDROID=1

PASS=0
step() {
  local name="$1"; shift
  if "$@"; then
    printf 'PASS  %s\n' "$name"; PASS=$((PASS + 1))
  else
    printf 'FAIL  %s\n' "$name" >&2
    exit 1
  fi
}

shell_syntax() {
  local f
  for f in scripts/*.sh odm_stack_ctl.sh overhaul_termux.sh fixsnake-v2.sh compile-best-average.sh; do
    [[ -f "$f" ]] || continue
    bash -n "$f" || { echo "syntax error: $f" >&2; return 1; }
  done
}
js_syntax() { node --check server.cjs && node --check tg_bridge.cjs && node --check app/src/main/assets/local-link-index.js; }
server_tests() { env -u NODE_TEST_CONTEXT node --test tests/*.test.cjs; }
asset_integrity() { node tests/asset_integrity.cjs; }
manifest_policy() {
  local m=app/src/main/AndroidManifest.xml
  ! grep -q 'android.permission.INTERNET' "$m" && ! grep -q 'usesCleartextTraffic="true"' "$m" || return 1
  # Network permission may only come from the lan/online flavor manifests.
  grep -q 'android.permission.INTERNET' app/src/lan/AndroidManifest.xml &&
    grep -q 'android.permission.INTERNET' app/src/online/AndroidManifest.xml &&
    [[ ! -e app/src/offline/AndroidManifest.xml ]] &&
    grep -q 'cleartextTrafficPermitted="false"' app/src/online/res/xml/network_security_config.xml
}

step "shell syntax" shell_syntax
step "javascript syntax" js_syntax
step "server endpoint & path-safety tests" server_tests
step "offline asset integrity" asset_integrity
step "manifest: INTERNET only in lan/online flavors" manifest_policy
if (( ANDROID )); then
  step "gradle unit tests" ./gradlew --console=plain :app:testOfflineDebugUnitTest
fi

if command -v sha256sum >/dev/null 2>&1; then
  sha256sum README.md SECURITY.md server.cjs odm_stack_ctl.sh index.html > SHA256SUMS.manifest
  echo "wrote SHA256SUMS.manifest"
fi
echo "verify_and_package: $PASS checks passed$([[ $ANDROID -eq 0 ]] && echo ' (Android tests NOT RUN; pass --android)')"
