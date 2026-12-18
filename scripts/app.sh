#!/usr/bin/env bash
# One-word entry point for the three network builds.
# Usage: scripts/app.sh <offline|lan|online> [build|install|verify|all] [extra build_install.sh args]
#   build    run unit tests and build the debug APK for the flavor (permissions verified)
#   install  build and install on one authorized adb device (or Termux handoff when run in Termux)
#   verify   resolve dependencies only (--check-only)
#   all      same as install
# Device restriction: set LEEG_ALLOWED_SERIALS=serial1,serial2 to limit adb installs.
set -Eeuo pipefail
ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
FLAVOR="${1:-}"; ACTION="${2:-build}"
case "$FLAVOR" in offline|lan|online) ;; *) echo "usage: $0 <offline|lan|online> [build|install|verify|all]" >&2; exit 2 ;; esac
shift || true; shift || true
RUN=(bash "$ROOT_DIR/scripts/build_install.sh" --flavor "$FLAVOR")
case "$ACTION" in
  build)   exec "${RUN[@]}" --tests "$@" ;;
  verify)  exec "${RUN[@]}" --check-only "$@" ;;
  install|all)
    if [[ -n "${TERMUX_VERSION:-}" ]]; then target=termux; else target=adb; fi
    exec "${RUN[@]}" --tests --install "$target" "$@" ;;
  *) echo "unknown action: $ACTION" >&2; exit 2 ;;
esac
