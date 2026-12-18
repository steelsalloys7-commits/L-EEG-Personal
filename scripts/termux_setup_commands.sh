#!/usr/bin/env bash
# Creates ~/bin/leeg-offline, leeg-lan, leeg-online (idempotent). Each forwards to scripts/app.sh.
# Usage: bash scripts/termux_setup_commands.sh   then: leeg-lan install
set -Eeuo pipefail
ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
BIN="${LEEG_BIN_DIR:-$HOME/bin}"
mkdir -p "$BIN"
for flavor in offline lan online; do
  target="$BIN/leeg-$flavor"
  printf '#!/usr/bin/env bash\nexec bash %q %s "$@"\n' "$ROOT_DIR/scripts/app.sh" "$flavor" > "$target"
  chmod 755 "$target"
  echo "wrote $target"
done
case ":$PATH:" in *":$BIN:"*) ;; *) echo "add to PATH: export PATH=\"$BIN:\$PATH\"" ;; esac
echo "usage: leeg-<offline|lan|online> [build|install|verify]"
