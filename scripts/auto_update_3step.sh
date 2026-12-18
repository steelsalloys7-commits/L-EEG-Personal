#!/usr/bin/env bash
# ==============================================================================
# L-EEG-Personal (SY4-EEG BlockMind // Control Room v8.0)
# 3-Step Automated Updater with FailstackOnlyVault Rollback & Loopback Hot-Swap
#
#   [1/3] FETCH_SYNC_SNAPSHOT  — Checkpoint to FailstackOnlyVault, validate
#         zero-secret Git remote rules, fast-forward sync, & refresh ODM topology
#   [2/3] REBUILD_VERIFY_BUNDLE — Stage deterministic zero-dependency full-stack
#         inlined bundle + standalone HTML, run [4/4] Last Result Testing & SHA-256
#   [3/3] ACTIVATE_RESTART_SYNC — Atomic promotion to dist/, live loopback
#         Unicirc "Restart" - check (ISA_05), & optional compiled release tag push
#
# Automatic Rollback (ISA_07):
#   Any failure after Step 1 checkpoint quarantines diagnostics into
#   build/failstack_vault/, restores previous HEAD + dist/ artifacts + server,
#   sets ROLLBACK_RESTORED=1, and exits with code 3.
# ==============================================================================
set -Eeuo pipefail
IFS=$'\n\t'

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
export GIT_DISCOVERY_ACROSS_FILESYSTEM=0
export NEEDLE_TELEMETRY=0
export DO_NOT_TRACK=1

DEFAULT_REMOTE_URL="https://github.com/steelsalloys7-commits/L-EEG-Personal.git"
REMOTE_NAME="${AUTO_UPDATE_REMOTE:-origin}"
REMOTE_URL="${AUTO_UPDATE_REMOTE_URL:-}"
TARGET_BRANCH="${AUTO_UPDATE_BRANCH:-main}"
RELEASE_TAG="${AUTO_UPDATE_TAG:-}"
STEP_TARGET="all"
OFFLINE_MODE=0
PUSH_TAG="${AUTO_UPDATE_PUSH:-0}"
GITHUB_RELEASE=0
RESTART_SERVER=0
STOP_SERVER_CMD=0
RUNTIME_KIND="auto"
SKIP_IF_UNCHANGED=0
QUALIFYING_ONLY="${AUTO_UPDATE_QUALIFYING_ONLY:-0}"
AUTOSTASH=0
ALLOW_LOCAL_REMOTE=0
WITH_ANDROID_TESTS=0
FORCE_TAG=1
ROLLBACK_CMD=0
STATUS_ONLY=0
WATCH_INTERVAL=0
MAX_WATCH_CYCLES=0

CURRENT_STAGE="INIT"
CHECKPOINT_READY=0
FAST_FORWARDED=0
STASH_CREATED=0
PRE_UPDATE_HEAD=""
PRE_TAG_NAME=""
PRE_TAG_SHA=""
STAGE_DIST=""
ROLLBACK_TRIGGERED=0

VAULT_ROOT="$ROOT_DIR/build/failstack_vault"
LATEST_VAULT="$VAULT_ROOT/latest"
STATUS_JSON="$ROOT_DIR/build/auto-update-status.json"
RUN_DIR="${ODM_STATE_DIR:-$ROOT_DIR/.odm_runtime}"
PORT="${ODM_PORT:-8420}"
HOST="127.0.0.1"
BUNDLE_PID_FILE="$RUN_DIR/bundle_server.pid"
BUNDLE_LOG_FILE="$RUN_DIR/bundle_server.log"
ODM_PID_FILE="$RUN_DIR/server.pid"

usage() {
  cat <<'EOF'
Usage: bash scripts/auto_update_3step.sh [options]

Executes the 3-step automated update pipeline for L-EEG-Personal:
  Step 1 [1/3]: Snapshot rollback checkpoint, verify Git remote rules & fast-forward sync
  Step 2 [2/3]: Compile & self-test deterministic single-file full-stack bundle in staging
  Step 3 [3/3]: Atomically promote dist/, run Unicirc "Restart" - check, & sync release tag

Options:
  --step <1|2|3|all>          Execute a single step or all 3 steps atomically (default: all)
  --remote <name>             Git remote name (default: origin)
  --remote-url <url>          Explicit Git remote URL to set/enforce
  --branch <branch>           Branch to fetch and fast-forward (default: main)
  --tag <tag>                 Explicit release tag (default: v<versionName>.<versionCode>-<shortsha>)
  --offline                   Air-gapped deterministic self-update (skips Git network fetch/push)
  --push                      Atomically push verified compiled release tag in Step 3
  --no-push                   Keep update & compiled release tag strictly local (default)
  --github-release            Attach updated bundle & manifest to GitHub Releases (requires --push)
  --restart-server            Start or hot-restart loopback server on 127.0.0.1:${ODM_PORT:-8420}
  --runtime <bundle|odm|auto> Runtime to run when restarting server (default: auto -> bundle)
  --stop-server               Stop any active loopback bundle/ODM server and exit
  --skip-if-unchanged         Skip Step 2 recompile when remote HEAD and verified dist/ match
  --qualifying-only           Apply & push only new commits/upgrades that pass all security/test gates
  --autostash                 Temporarily stash uncommitted tracked edits before Step 1 sync
  --allow-local-remote        Permit local directory or file:// Git remotes (CI / local testing)
  --with-android-tests        Include Gradle unit tests (:app:testDebugUnitTest) in Step 2
  --watch <seconds>           Continuously poll & run 3-step auto-update every <seconds>
  --max-cycles <count>        Stop --watch loop after <count> cycles (0 = unbounded)
  --rollback                  Immediately restore last checkpoint from build/failstack_vault/latest
  --status                    Print machine-readable 3-step update status JSON and exit
  -h, --help                  Show this help message
EOF
}

while (($#)); do
  case "$1" in
    --step)
      (($# >= 2)) || { echo "[auto-update] ERROR: --step requires 1, 2, 3, or all" >&2; exit 2; }
      case "$2" in
        1|2|3|all) STEP_TARGET="$2" ;;
        *) echo "[auto-update] ERROR: invalid --step '$2' (expected 1, 2, 3, or all)" >&2; exit 2 ;;
      esac
      shift 2 ;;
    --remote)
      (($# >= 2)) || { echo "[auto-update] ERROR: --remote requires a name" >&2; exit 2; }
      REMOTE_NAME="$2"; shift 2 ;;
    --remote-url)
      (($# >= 2)) || { echo "[auto-update] ERROR: --remote-url requires a URL" >&2; exit 2; }
      REMOTE_URL="$2"; shift 2 ;;
    --branch)
      (($# >= 2)) || { echo "[auto-update] ERROR: --branch requires a branch name" >&2; exit 2; }
      TARGET_BRANCH="$2"; shift 2 ;;
    --tag)
      (($# >= 2)) || { echo "[auto-update] ERROR: --tag requires a value" >&2; exit 2; }
      RELEASE_TAG="$2"; shift 2 ;;
    --offline)
      OFFLINE_MODE=1; PUSH_TAG=0; shift ;;
    --push)
      PUSH_TAG=1; shift ;;
    --no-push|--dry-run)
      PUSH_TAG=0; shift ;;
    --github-release)
      GITHUB_RELEASE=1; shift ;;
    --restart-server)
      RESTART_SERVER=1; shift ;;
    --runtime)
      (($# >= 2)) || { echo "[auto-update] ERROR: --runtime requires bundle, odm, or auto" >&2; exit 2; }
      case "$2" in
        bundle|odm|auto) RUNTIME_KIND="$2" ;;
        *) echo "[auto-update] ERROR: invalid --runtime '$2'" >&2; exit 2 ;;
      esac
      shift 2 ;;
    --stop-server)
      STOP_SERVER_CMD=1; shift ;;
    --skip-if-unchanged)
      SKIP_IF_UNCHANGED=1; shift ;;
    --qualifying-only)
      QUALIFYING_ONLY=1; SKIP_IF_UNCHANGED=1; FORCE_TAG=0; shift ;;
    --autostash)
      AUTOSTASH=1; shift ;;
    --allow-local-remote)
      ALLOW_LOCAL_REMOTE=1; shift ;;
    --with-android-tests)
      WITH_ANDROID_TESTS=1; shift ;;
    --watch)
      (($# >= 2)) || { echo "[auto-update] ERROR: --watch requires positive integer seconds" >&2; exit 2; }
      [[ "$2" =~ ^[0-9]+$ ]] && (( $2 >= 1 )) || { echo "[auto-update] ERROR: invalid --watch interval '$2'" >&2; exit 2; }
      WATCH_INTERVAL="$2"; shift 2 ;;
    --max-cycles)
      (($# >= 2)) || { echo "[auto-update] ERROR: --max-cycles requires non-negative integer" >&2; exit 2; }
      [[ "$2" =~ ^[0-9]+$ ]] || { echo "[auto-update] ERROR: invalid --max-cycles '$2'" >&2; exit 2; }
      MAX_WATCH_CYCLES="$2"; shift 2 ;;
    --rollback)
      ROLLBACK_CMD=1; shift ;;
    --status|--status-json)
      STATUS_ONLY=1; shift ;;
    -h|--help)
      usage; exit 0 ;;
    *)
      echo "[auto-update] ERROR: unknown option '$1'" >&2
      usage >&2
      exit 2 ;;
  esac
done

detect_runtime_env() {
  if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
    echo "github-actions"
  elif [[ -n "${TERMUX_VERSION:-}" && -d /system/bin ]]; then
    echo "termux-native"
  elif grep -qi 'proot' /proc/self/status 2>/dev/null || [[ -n "${PROOT_TMP_DIR:-}" ]]; then
    echo "proot"
  elif [[ -d /data/data/com.termux ]]; then
    echo "termux-native"
  else
    echo "workstation"
  fi
}

ENV_KIND="$(detect_runtime_env)"
if [[ "$ENV_KIND" == "termux-native" ]]; then
  export PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
  export PATH="$PREFIX/bin:$PATH"
elif [[ "$ENV_KIND" == "proot" ]]; then
  unset ANDROID_ROOT ANDROID_DATA || true
fi

umask 077
LOG_DIR="$ROOT_DIR/build/logs"
mkdir -p "$LOG_DIR" "$VAULT_ROOT"
LOG_FILE="${AUTO_UPDATE_LOG:-$LOG_DIR/auto-update-3step-$(date -u +%Y%m%dT%H%M%SZ)-$$.log}"
touch "$LOG_FILE"
umask 022

log_line() {
  printf '[%s] [%s] %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$CURRENT_STAGE" "$*" >> "$LOG_FILE"
}

info() {
  printf '[auto-update] [%s] %s\n' "$CURRENT_STAGE" "$*"
  log_line "INFO: $*"
}

pid_alive() {
  local pf="$1"
  [[ -f "$pf" ]] || return 1
  local pid
  pid="$(tr -d '[:space:]' < "$pf" 2>/dev/null || true)"
  [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null
}

stop_pid_file() {
  local pf="$1"
  if pid_alive "$pf"; then
    local pid
    pid="$(tr -d '[:space:]' < "$pf")"
    kill "$pid" 2>/dev/null || true
    local i
    for i in 1 2 3 4 5 6; do
      kill -0 "$pid" 2>/dev/null || break
      sleep 0.2
    done
    kill -9 "$pid" 2>/dev/null || true
  fi
  rm -f "$pf"
}

probe_http_health() {
  local port="$1" req_path="${2:-/api/health}"
  node -e '
    const http = require("http");
    const req = http.get(
      { host: "127.0.0.1", port: Number(process.argv[1]), path: process.argv[2], agent: false, headers: { Connection: "close" }, timeout: 2500 },
      (res) => {
        let body = "";
        res.on("data", (d) => (body += d));
        res.on("end", () => {
          if (res.statusCode !== 200) process.exit(1);
          process.stdout.write(body);
          process.exit(0);
        });
      }
    );
    req.on("error", () => process.exit(1));
    req.on("timeout", () => { req.destroy(); process.exit(1); });
  ' "$port" "$req_path"
}

detect_active_server_kind() {
  if pid_alive "$BUNDLE_PID_FILE"; then
    echo "bundle"
  elif pid_alive "$ODM_PID_FILE"; then
    echo "odm"
  else
    echo "none"
  fi
}

start_loopback_server() {
  local kind="$1"
  mkdir -p "$RUN_DIR"
  stop_pid_file "$BUNDLE_PID_FILE"
  stop_pid_file "$ODM_PID_FILE"

  if [[ "$kind" == "odm" ]]; then
    ODM_PORT="$PORT" ODM_STATE_DIR="$RUN_DIR" bash "$ROOT_DIR/scripts/deploy_termux_proot.sh" start >/dev/null
    return 0
  fi

  local bundle_js="$ROOT_DIR/dist/l-eeg-personal-release-bundle.cjs"
  [[ -f "$bundle_js" ]] || return 1

  # Detach bundle daemon cleanly so non-interactive subshells do not block on open FDs
  (
    set -m
    ODM_HOST="$HOST" ODM_PORT="$PORT" ODM_STATE_DIR="$RUN_DIR" \
      nohup node "$bundle_js" >"$BUNDLE_LOG_FILE" 2>&1 </dev/null &
    echo $! > "$BUNDLE_PID_FILE"
  )

  local i
  for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
    if probe_http_health "$PORT" "/api/health" >/dev/null 2>&1; then
      return 0
    fi
    pid_alive "$BUNDLE_PID_FILE" || break
    sleep 0.25
  done
  rm -f "$BUNDLE_PID_FILE"
  return 1
}

stop_all_loopback_servers() {
  stop_pid_file "$BUNDLE_PID_FILE"
  if [[ -f "$ODM_PID_FILE" ]]; then
    ODM_PORT="$PORT" ODM_STATE_DIR="$RUN_DIR" bash "$ROOT_DIR/scripts/deploy_termux_proot.sh" stop >/dev/null 2>&1 || stop_pid_file "$ODM_PID_FILE"
  fi
}

PERSISTENT_STAGE_DIST="$ROOT_DIR/build/staging_dist"

cleanup_staging_on_error() {
  if [[ -d "$PERSISTENT_STAGE_DIST" ]]; then
    rm -rf "$PERSISTENT_STAGE_DIST" || true
  fi
}

restore_from_checkpoint() {
  local reason="$1"
  local cp_json="$LATEST_VAULT/checkpoint.json"
  if [[ ! -f "$cp_json" ]]; then
    printf '[auto-update] [ROLLBACK] ERROR: No checkpoint found at %s\n' "$cp_json" >&2
    return 1
  fi

  local prev_head prev_server_kind had_dist prev_tag prev_tag_sha
  prev_head="$(node -e 'console.log(JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")).previousHeadSha || "")' "$cp_json")"
  prev_server_kind="$(node -e 'console.log(JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")).previousServerKind || "none")' "$cp_json")"
  had_dist="$(node -e 'console.log(JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")).hadDistArtifacts ? "1" : "0")' "$cp_json")"
  prev_tag="$(node -e 'console.log(JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")).previousTagName || "")' "$cp_json")"
  prev_tag_sha="$(node -e 'console.log(JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")).previousTagSha || "")' "$cp_json")"

  # Quarantine failure metadata into FailstackOnlyVault (ISA_07)
  local quarantine_file="$VAULT_ROOT/quarantine-$(date -u +%Y%m%dT%H%M%SZ)-$$.json"
  FAILED_STAGE="$CURRENT_STAGE" REASON="$reason" PREV_HEAD="$prev_head" node -e '
    const fs = require("fs");
    fs.writeFileSync(process.argv[1], JSON.stringify({
      schema: "L-EEG-FAILSTACK-QUARANTINE-v1",
      quarantinedAt: new Date().toISOString(),
      failedStage: process.env.FAILED_STAGE,
      reason: process.env.REASON,
      restoredHeadSha: process.env.PREV_HEAD,
      policy: "ISA_07_FORCE_DENY_UNTIL_LAST_RESULT_TESTING"
    }, null, 2) + "\n");
  ' "$quarantine_file"

  if [[ -n "$prev_head" ]] && git cat-file -e "${prev_head}^{commit}" 2>/dev/null; then
    local cur_head
    cur_head="$(git rev-parse HEAD 2>/dev/null || true)"
    if [[ "$cur_head" != "$prev_head" ]]; then
      git reset --hard "$prev_head" >/dev/null
    fi
  fi

  # Restore or clean release tag mutated during aborted run
  if [[ -n "${EFFECTIVE_TAG:-}" && "${EFFECTIVE_TAG:-}" != "$prev_tag" ]]; then
    git tag -d "$EFFECTIVE_TAG" >/dev/null 2>&1 || true
  fi
  if [[ -n "$prev_tag" ]]; then
    if [[ -n "$prev_tag_sha" ]]; then
      git update-ref "refs/tags/$prev_tag" "$prev_tag_sha" >/dev/null 2>&1 || true
    else
      git tag -d "$prev_tag" >/dev/null 2>&1 || true
    fi
  fi

  if [[ "$had_dist" == "1" && -d "$LATEST_VAULT/dist_backup" ]]; then
    mkdir -p "$ROOT_DIR/dist"
    rm -f "$ROOT_DIR/dist/"* 2>/dev/null || true
    cp -a "$LATEST_VAULT/dist_backup/." "$ROOT_DIR/dist/"
  fi

  if (( STASH_CREATED )); then
    git stash pop --quiet >/dev/null 2>&1 || true
    STASH_CREATED=0
  fi

  if [[ "$prev_server_kind" == "bundle" || "$prev_server_kind" == "odm" ]]; then
    start_loopback_server "$prev_server_kind" || true
  fi

  printf '[auto-update] [ROLLBACK] Restored FailstackOnlyVault checkpoint (%s). ROLLBACK_RESTORED=1\n' "${prev_head:0:7}" >&2
  return 0
}

fail_and_rollback() {
  local msg="$1"
  printf '[auto-update] [%s] ERROR: %s\n' "$CURRENT_STAGE" "$msg" >&2
  log_line "ERROR: $msg"
  cleanup_staging_on_error
  if (( CHECKPOINT_READY )) && (( ! ROLLBACK_TRIGGERED )); then
    ROLLBACK_TRIGGERED=1
    restore_from_checkpoint "$msg" || true
  fi
  exit 3
}

trap 'fail_and_rollback "Unhandled error at line $LINENO (RUN_BLOCKED=1)"' ERR

validate_remote_url() {
  local url="$1" allow_local="$2"
  [[ -n "$url" ]] || return 1
  if [[ "$url" =~ ^[a-zA-Z][a-zA-Z0-9+.-]*://[^/@]+@ ]]; then
    echo "Embedded credentials in Git remote URL are prohibited (ISA_02)" >&2
    return 1
  fi
  if [[ "$url" =~ ^http:// ]] || [[ "$url" =~ ^git:// ]]; then
    echo "Insecure cleartext Git transport is prohibited ($url)" >&2
    return 1
  fi
  if [[ "$url" =~ ^https:// ]] || [[ "$url" =~ ^ssh:// ]] || [[ "$url" =~ ^git@[A-Za-z0-9._-]+:[A-Za-z0-9._/-]+$ ]]; then
    return 0
  fi
  if (( allow_local )) && { [[ "$url" =~ ^file:// ]] || [[ -d "$url" ]]; }; then
    return 0
  fi
  echo "Unsupported Git remote URL '$url' (pass --allow-local-remote for local test remotes)" >&2
  return 1
}

resolve_tag_for_head() {
  if [[ -n "$RELEASE_TAG" ]]; then
    printf '%s' "$RELEASE_TAG"
    return 0
  fi
  local vname vcode ssha
  vname="$(sed -n 's/.*versionName[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$ROOT_DIR/app/build.gradle.kts" | head -n 1)"
  vcode="$(sed -n 's/.*versionCode[[:space:]]*=[[:space:]]*\([0-9][0-9]*\).*/\1/p' "$ROOT_DIR/app/build.gradle.kts" | head -n 1)"
  ssha="$(git -C "$ROOT_DIR" rev-parse --short=7 HEAD)"
  printf 'v%s.%s-%s' "${vname:-1.0}" "${vcode:-1}" "$ssha"
}

ensure_odm_sync() {
  if command -v python3 >/dev/null 2>&1 && [[ -f "$ROOT_DIR/odm_stack_ctl.sh" ]]; then
    ODM_STATE_DIR="$RUN_DIR" bash "$ROOT_DIR/odm_stack_ctl.sh" SYNC >/dev/null
  else
    mkdir -p "$RUN_DIR"
    [[ -f "$RUN_DIR/gate_status" ]] || printf 'OFF\n' > "$RUN_DIR/gate_status"
    RUN_DIR="$RUN_DIR" node -e '
      const fs = require("fs"), path = require("path");
      const masked = 0x0700 | 0x200F;
      const low15 = masked & 0x7FFF;
      let n = low15, ones = 0; while (n) { ones += n & 1; n >>= 1; }
      const reg = low15 | ((ones % 2) << 15);
      const report = {
        schema: "STEELS-ODM-TOPOLOGY-v1",
        deterministic_sync: "v2026.04.12-DET-SYNC",
        timestamp: Math.floor(Date.now() / 1000),
        domains: [
          { id: "DOM-01" }, { id: "DOM-02" }, { id: "DOM-03" }, { id: "DOM-04" }, { id: "DOM-05" }
        ],
        register_hygiene: {
          raw_hex: "0x0700",
          enforced_hex: "0x" + reg.toString(16).toUpperCase().padStart(4, "0"),
          mask: "0x200F",
          b15_parity: (reg >> 15) & 1
        }
      };
      fs.writeFileSync(path.join(process.env.RUN_DIR, "odm_preflight_report.json"), JSON.stringify(report, null, 2) + "\n");
    '
  fi
}

run_single_cycle() {
  cd "$ROOT_DIR"
  CHECKPOINT_READY=0
  FAST_FORWARDED=0
  STASH_CREATED=0
  ROLLBACK_TRIGGERED=0
  SYNC_STATE="SKIPPED"
  REBUILD_MODE="SKIPPED"
  RESTART_RESULT="SKIPPED"
  PUSH_RESULT="LOCAL_ONLY"
  REMOTE_TAG_EXISTS=0
  QUALIFYING_VERDICT="STANDARD_3STEP_RUN"
  if (( QUALIFYING_ONLY )); then
    SKIP_IF_UNCHANGED=1
    FORCE_TAG=0
  fi

  command -v git >/dev/null 2>&1 || fail_and_rollback "git is required"
  command -v node >/dev/null 2>&1 || fail_and_rollback "node (>= 18) is required"
  command -v sha256sum >/dev/null 2>&1 || fail_and_rollback "sha256sum is required"
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail_and_rollback "Not inside a Git worktree ($ROOT_DIR)"

  PRE_UPDATE_HEAD="$(git rev-parse HEAD)"
  ACTIVE_SERVER_BEFORE="$(detect_active_server_kind)"
  if [[ "$STEP_TARGET" != "1" && "$STEP_TARGET" != "all" && -f "$LATEST_VAULT/checkpoint.json" ]]; then
    CHECKPOINT_READY=1
  fi

  # ============================================================================
  # STEP 1 [1/3]: SNAPSHOT CHECKPOINT, VERIFY REMOTE & FAST-FORWARD SYNC
  # ============================================================================
  if [[ "$STEP_TARGET" == "all" || "$STEP_TARGET" == "1" ]]; then
    CURRENT_STAGE="STEP_1_SYNC"
    info "[1/3] Capturing FailstackOnlyVault checkpoint and verifying repository hygiene..."

    TRACKED_SECRETS="$(git ls-files | grep -E '(^|/)\.env$|(^|/).*\.(jks|keystore|pem|p12|pfx)$|(^|/)\.odm_runtime/' || true)"
    [[ -z "$TRACKED_SECRETS" ]] || fail_and_rollback "Tracked secret/runtime files prohibited (ISA_02): $TRACKED_SECRETS"

    DIRTY_TRACKED="$(git status --porcelain --untracked-files=no)"
    if [[ -n "$DIRTY_TRACKED" ]]; then
      if (( AUTOSTASH )); then
        git stash push -q -m "auto-update-3step-autostash-$(date -u +%Y%m%dT%H%M%SZ)"
        STASH_CREATED=1
        info "[1/3] Autostashed uncommitted tracked modifications."
      elif (( ! OFFLINE_MODE )); then
        fail_and_rollback "Tracked working tree has uncommitted changes; commit them, pass --autostash, or use --offline"
      fi
    fi

    # Snapshot current HEAD & dist/ into build/failstack_vault/latest/
    rm -rf "$LATEST_VAULT"
    mkdir -p "$LATEST_VAULT/dist_backup"
    HAD_DIST=0
    if [[ -f "$ROOT_DIR/dist/l-eeg-personal-release-bundle.cjs" ]]; then
      HAD_DIST=1
      cp -a "$ROOT_DIR/dist/." "$LATEST_VAULT/dist_backup/"
    fi
    PRE_TAG_NAME="$(resolve_tag_for_head)"
    PRE_TAG_SHA="$(git rev-parse -q --verify "refs/tags/$PRE_TAG_NAME" 2>/dev/null || true)"

    PREV_HEAD="$PRE_UPDATE_HEAD" PREV_SRV="$ACTIVE_SERVER_BEFORE" HAD_DIST="$HAD_DIST" \
    PRE_TAG_NAME="$PRE_TAG_NAME" PRE_TAG_SHA="$PRE_TAG_SHA" node -e '
      const fs = require("fs");
      fs.writeFileSync(process.argv[1], JSON.stringify({
        schema: "L-EEG-FAILSTACK-CHECKPOINT-v1",
        createdAt: new Date().toISOString(),
        previousHeadSha: process.env.PREV_HEAD,
        previousServerKind: process.env.PREV_SRV,
        hadDistArtifacts: process.env.HAD_DIST === "1",
        previousTagName: process.env.PRE_TAG_NAME,
        previousTagSha: process.env.PRE_TAG_SHA
      }, null, 2) + "\n");
    ' "$LATEST_VAULT/checkpoint.json"
    CHECKPOINT_READY=1

    # Configure and validate Git remote rules
    EXISTING_URL="$(git remote get-url "$REMOTE_NAME" 2>/dev/null || true)"
    EFF_REMOTE_URL="${REMOTE_URL:-${EXISTING_URL:-$DEFAULT_REMOTE_URL}}"
    validate_remote_url "$EFF_REMOTE_URL" "$ALLOW_LOCAL_REMOTE" || fail_and_rollback "Remote URL rejected for '$REMOTE_NAME'"

    if git remote get-url "$REMOTE_NAME" >/dev/null 2>&1; then
      git remote set-url "$REMOTE_NAME" "$EFF_REMOTE_URL"
      git remote set-url --push "$REMOTE_NAME" "$EFF_REMOTE_URL"
    else
      git remote add "$REMOTE_NAME" "$EFF_REMOTE_URL"
      git remote set-url --push "$REMOTE_NAME" "$EFF_REMOTE_URL"
    fi
    git config --local "remote.${REMOTE_NAME}.fetch" "+refs/heads/*:refs/remotes/${REMOTE_NAME}/*"
    git config --local "remote.${REMOTE_NAME}.prune" "true"
    git config --local "fetch.pruneTags" "false"
    git config --local "push.followTags" "false"
    git config --local "transfer.fsckObjects" "true"
    git config --local "fetch.fsckObjects" "true"
    git config --local "receive.fsckObjects" "true"
    if git remote get-url upstream >/dev/null 2>&1; then
      git remote set-url --push upstream "DISABLED_UPSTREAM_PUSH_LOCKED"
    fi

    if (( OFFLINE_MODE )); then
      SYNC_STATE="OFFLINE_DETERMINISTIC"
      info "[1/3] Offline mode enabled: skipping network fetch (HEAD=${PRE_UPDATE_HEAD:0:7})."
    else
      info "[1/3] Fetching '$TARGET_BRANCH' and tags from '$REMOTE_NAME' ($EFF_REMOTE_URL)..."
      git fetch --tags --quiet "$REMOTE_NAME" "$TARGET_BRANCH" || fail_and_rollback "git fetch failed from '$REMOTE_NAME'"
      REMOTE_HEAD="$(git rev-parse FETCH_HEAD)"
      if [[ "$REMOTE_HEAD" == "$PRE_UPDATE_HEAD" ]]; then
        SYNC_STATE="UP_TO_DATE"
        info "[1/3] Repository already up to date at ${PRE_UPDATE_HEAD:0:7}."
      elif git merge-base --is-ancestor "$PRE_UPDATE_HEAD" "$REMOTE_HEAD"; then
        git merge --ff-only --quiet FETCH_HEAD || fail_and_rollback "Fast-forward merge failed"
        FAST_FORWARDED=1
        SYNC_STATE="FAST_FORWARDED"
        info "[1/3] Fast-forwarded ${TARGET_BRANCH}: ${PRE_UPDATE_HEAD:0:7} -> ${REMOTE_HEAD:0:7}."
      elif git merge-base --is-ancestor "$REMOTE_HEAD" "$PRE_UPDATE_HEAD"; then
        SYNC_STATE="LOCAL_AHEAD"
        info "[1/3] Local HEAD (${PRE_UPDATE_HEAD:0:7}) is ahead of '${REMOTE_NAME}/${TARGET_BRANCH}' (${REMOTE_HEAD:0:7}); preserving local commits."
      else
        fail_and_rollback "Branch '${TARGET_BRANCH}' diverged from '${REMOTE_NAME}/${TARGET_BRANCH}'; refusing non-fast-forward overwrite (ISA_07 FORCE_DENY)"
      fi
    fi

    ensure_odm_sync || fail_and_rollback "ODM topology preflight sync failed"
    info "[1/3] Step 1 PASS (syncState=${SYNC_STATE}, odmSchema=STEELS-ODM-TOPOLOGY-v1)."
  fi

  POST_SYNC_HEAD="$(git rev-parse HEAD)"
  EFFECTIVE_TAG="$(resolve_tag_for_head)"
  if (( ! OFFLINE_MODE )) && git remote get-url "$REMOTE_NAME" >/dev/null 2>&1; then
    if git ls-remote --exit-code --tags "$REMOTE_NAME" "refs/tags/${EFFECTIVE_TAG}" >/dev/null 2>&1; then
      REMOTE_TAG_EXISTS=1
    fi
  fi
  if (( QUALIFYING_ONLY )); then
    if (( REMOTE_TAG_EXISTS )) && [[ "$SYNC_STATE" == "UP_TO_DATE" || "$SYNC_STATE" == "SKIPPED" ]]; then
      QUALIFYING_VERDICT="NO_NEW_QUALIFYING_UPDATES"
      info "Qualifying gate: remote tag '${EFFECTIVE_TAG}' already published for HEAD (${POST_SYNC_HEAD:0:7}); no new qualifying updates."
    else
      QUALIFYING_VERDICT="QUALIFYING_UPDATE_APPLIED"
      info "Qualifying gate: candidate update/upgrade detected (${EFFECTIVE_TAG}); enforcing full verification gates."
    fi
  fi

  # ============================================================================
  # STEP 2 [2/3]: REBUILD & SELF-TEST SINGLE-FILE INLINED RELEASE BUNDLE
  # ============================================================================
  if [[ "$STEP_TARGET" == "all" || "$STEP_TARGET" == "2" ]]; then
    CURRENT_STAGE="STEP_2_REBUILD"
    CAN_SKIP_REBUILD=0
    if (( SKIP_IF_UNCHANGED )) && [[ "$SYNC_STATE" == "UP_TO_DATE" || "$SYNC_STATE" == "OFFLINE_DETERMINISTIC" ]] && \
       [[ -f "$ROOT_DIR/dist/SHA256SUMS.release" && -f "$ROOT_DIR/dist/release-manifest.json" && -f "$ROOT_DIR/dist/l-eeg-personal-release-bundle.cjs" ]]; then
      MANIFEST_COMMIT="$(node -e 'try{console.log(JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")).gitCommit||"")}catch(_){console.log("")}' "$ROOT_DIR/dist/release-manifest.json")"
      if [[ "$MANIFEST_COMMIT" == "$POST_SYNC_HEAD" ]] && (cd "$ROOT_DIR/dist" && sha256sum -c --status SHA256SUMS.release 2>/dev/null); then
        CAN_SKIP_REBUILD=1
      fi
    fi

    if (( CAN_SKIP_REBUILD )); then
      info "[2/3] Verified existing dist/ matches HEAD (${POST_SYNC_HEAD:0:7}); running [4/4] Last Result Testing..."
      env -u NODE_TEST_CONTEXT node "$ROOT_DIR/dist/l-eeg-personal-release-bundle.cjs" --self-test >/dev/null \
        || fail_and_rollback "Cached bundle failed --self-test"
      REBUILD_MODE="CACHED_VERIFIED"
      info "[2/3] Step 2 PASS (mode=CACHED_VERIFIED, tag=${EFFECTIVE_TAG})."
    else
      STAGE_DIST="$PERSISTENT_STAGE_DIST"
      rm -rf "$STAGE_DIST"
      mkdir -p "$STAGE_DIST"
      info "[2/3] Compiling inlined full-stack bundle into isolated staging (${EFFECTIVE_TAG})..."

      BUILD_ARGS=(
        --tag "$EFFECTIVE_TAG"
        --remote "$REMOTE_NAME"
        --out-dir "$STAGE_DIST"
        --force-tag
        --no-push
      )
      if [[ -n "${EFF_REMOTE_URL:-}" ]]; then
        BUILD_ARGS+=(--remote-url "$EFF_REMOTE_URL")
      fi
      if (( ALLOW_LOCAL_REMOTE )); then
        BUILD_ARGS+=(--allow-local-remote)
      fi
      if (( WITH_ANDROID_TESTS )); then
        BUILD_ARGS+=(--with-android-tests)
      fi

      bash "$ROOT_DIR/scripts/ci_cd_deploy_release.sh" "${BUILD_ARGS[@]}" >/dev/null \
        || fail_and_rollback "Staged compilation or verification failed in ci_cd_deploy_release.sh"

      (cd "$STAGE_DIST" && sha256sum -c --status SHA256SUMS.release) \
        || fail_and_rollback "Staged SHA256SUMS.release check failed"

      env -u NODE_TEST_CONTEXT node "$STAGE_DIST/l-eeg-personal-release-bundle.cjs" --self-test >/dev/null \
        || fail_and_rollback "Staged bundle failed [4/4] Last Result Testing (--self-test)"

      REBUILD_MODE="RECOMPILED_STAGED"
      info "[2/3] Step 2 PASS (mode=RECOMPILED_STAGED, tag=${EFFECTIVE_TAG})."
    fi
  fi

  # ============================================================================
  # STEP 3 [3/3]: ATOMIC PROMOTION, UNICIRC RESTART-CHECK & RELEASE TAG SYNC
  # ============================================================================
  if [[ "$STEP_TARGET" == "all" || "$STEP_TARGET" == "3" ]]; then
    CURRENT_STAGE="STEP_3_ACTIVATE"
    if [[ -d "$PERSISTENT_STAGE_DIST" ]]; then
      STAGE_DIST="$PERSISTENT_STAGE_DIST"
    fi
    if [[ -n "$STAGE_DIST" && -d "$STAGE_DIST" ]]; then
      info "[3/3] Atomically promoting verified bundle from staging into dist/..."
      mkdir -p "$ROOT_DIR/dist"
      for artifact in "$STAGE_DIST"/*; do
        [[ -e "$artifact" ]] || continue
        base="$(basename "$artifact")"
        cp -a "$artifact" "$ROOT_DIR/dist/.${base}.tmp.$$"
        mv -f "$ROOT_DIR/dist/.${base}.tmp.$$" "$ROOT_DIR/dist/${base}"
      done
      rm -rf "$STAGE_DIST"
      STAGE_DIST=""
    fi

    [[ -f "$ROOT_DIR/dist/l-eeg-personal-release-bundle.cjs" ]] \
      || fail_and_rollback "dist/l-eeg-personal-release-bundle.cjs is missing before Step 3 activation"
    (cd "$ROOT_DIR/dist" && sha256sum -c --status SHA256SUMS.release) \
      || fail_and_rollback "Promoted dist/SHA256SUMS.release check failed"

    # ISA_05 Unicirc wrap&update -> "Restart" - check
    DESIRED_RUNTIME="$RUNTIME_KIND"
    if [[ "$DESIRED_RUNTIME" == "auto" ]]; then
      if [[ "$ACTIVE_SERVER_BEFORE" == "odm" ]]; then
        DESIRED_RUNTIME="odm"
      else
        DESIRED_RUNTIME="bundle"
      fi
    fi

    if (( RESTART_SERVER )) || [[ "$ACTIVE_SERVER_BEFORE" != "none" ]]; then
      info "[3/3] Hot-restarting loopback ${DESIRED_RUNTIME} server on http://${HOST}:${PORT}..."
      start_loopback_server "$DESIRED_RUNTIME" \
        || fail_and_rollback "Loopback server (${DESIRED_RUNTIME}) failed health check on ${HOST}:${PORT}"
      HEALTH_PAYLOAD="$(probe_http_health "$PORT" "/api/health")" \
        || fail_and_rollback "Post-restart /api/health probe failed"
      if [[ "$DESIRED_RUNTIME" == "bundle" ]]; then
        probe_http_health "$PORT" "/api/update/3step?rev=1" >/dev/null \
          || fail_and_rollback "Post-restart /api/update/3step probe failed"
      fi
      RESTART_RESULT="DAEMON_RESTARTED_${DESIRED_RUNTIME^^}_PASS"
      info "[3/3] Unicirc wrap&update: \"Restart\" - check = PASS (active on http://${HOST}:${PORT})."
    else
      # Ephemeral live socket probe on 127.0.0.1:0 to guarantee real HTTP readiness
      ODM_STATE_DIR="$RUN_DIR" node -e '
        const assert = require("assert");
        const http = require("http");
        const bundle = require(process.argv[1]);
        const srv = bundle.createServer({ stateDir: process.env.ODM_STATE_DIR });
        srv.listen(0, "127.0.0.1", () => {
          const port = srv.address().port;
          http.get({ host: "127.0.0.1", port, path: "/api/update/3step?rev=1" }, (res) => {
            let b = "";
            res.on("data", (d) => (b += d));
            res.on("end", () => {
              srv.close(() => {
                assert.strictEqual(res.statusCode, 200);
                const parsed = JSON.parse(b);
                assert.strictEqual(parsed.ok, true);
                assert.strictEqual(parsed.update.overallVerdict, "AUTO_UPDATE_3STEP_PASS");
                process.exit(0);
              });
            });
          }).on("error", (e) => { console.error(e); process.exit(1); });
        });
      ' "$ROOT_DIR/dist/l-eeg-personal-release-bundle.cjs" \
        || fail_and_rollback "Ephemeral loopback Unicirc Restart-Check failed"
      RESTART_RESULT="EPHEMERAL_RESTART_PROBE_PASS"
      info "[3/3] Unicirc wrap&update: \"Restart\" - check = PASS (ephemeral loopback socket verified)."
    fi

    if (( PUSH_TAG )) && (( ! OFFLINE_MODE )); then
      if (( QUALIFYING_ONLY )) && (( REMOTE_TAG_EXISTS )); then
        PUSH_RESULT="SKIPPED_ALREADY_TAGGED_${REMOTE_NAME}"
        info "[3/3] Qualifying gate: refs/tags/${EFFECTIVE_TAG} already exists on ${REMOTE_NAME}; skipping duplicate tag push."
      else
        git rev-parse -q --verify "refs/tags/${EFFECTIVE_TAG}" >/dev/null 2>&1 \
          || fail_and_rollback "Annotated release tag '${EFFECTIVE_TAG}' missing before push"
        info "[3/3] Pushing compiled release tag refs/tags/${EFFECTIVE_TAG} -> ${REMOTE_NAME}..."
        PUSH_FLAGS=(--atomic "$REMOTE_NAME" "refs/tags/${EFFECTIVE_TAG}:refs/tags/${EFFECTIVE_TAG}")
        if (( FORCE_TAG )); then
          PUSH_FLAGS=(--force "${PUSH_FLAGS[@]}")
        fi
        git push "${PUSH_FLAGS[@]}" || fail_and_rollback "Atomic git push of refs/tags/${EFFECTIVE_TAG} failed"
        PUSH_RESULT="TAG_PUSHED_${REMOTE_NAME}"

        if (( GITHUB_RELEASE )); then
          command -v gh >/dev/null 2>&1 || fail_and_rollback "--github-release requires gh CLI"
          if gh release view "$EFFECTIVE_TAG" >/dev/null 2>&1; then
            gh release upload "$EFFECTIVE_TAG" \
              "$ROOT_DIR/dist/l-eeg-personal-release-bundle.cjs" \
              "$ROOT_DIR/dist/l-eeg-personal-inlined.html" \
              "$ROOT_DIR/dist/release-manifest.json" \
              "$ROOT_DIR/dist/SHA256SUMS.release" --clobber
          else
            gh release create "$EFFECTIVE_TAG" \
              "$ROOT_DIR/dist/l-eeg-personal-release-bundle.cjs" \
              "$ROOT_DIR/dist/l-eeg-personal-inlined.html" \
              "$ROOT_DIR/dist/release-manifest.json" \
              "$ROOT_DIR/dist/SHA256SUMS.release" \
              --title "L-EEG-Personal ${EFFECTIVE_TAG} (3-Step Auto-Updated Bundle)" \
              --notes "Automated 3-step verified full-stack release (${POST_SYNC_HEAD})."
          fi
          PUSH_RESULT="TAG_AND_GH_RELEASE_PUBLISHED"
        fi
      fi
    fi

    info "[3/3] Step 3 PASS (restart=${RESTART_RESULT}, deploy=${PUSH_RESULT})."
  fi

  if (( STASH_CREATED )); then
    git stash pop --quiet || fail_and_rollback "Autostash pop encountered a conflict"
    STASH_CREATED=0
  fi

  BUNDLE_SHA="$( [[ -f "$ROOT_DIR/dist/l-eeg-personal-release-bundle.cjs" ]] && sha256sum "$ROOT_DIR/dist/l-eeg-personal-release-bundle.cjs" | awk '{print $1}' || echo "" )"
  HTML_SHA="$( [[ -f "$ROOT_DIR/dist/l-eeg-personal-inlined.html" ]] && sha256sum "$ROOT_DIR/dist/l-eeg-personal-inlined.html" | awk '{print $1}' || echo "" )"

  CURRENT_STAGE="COMPLETE"
  PREV_HEAD="$PRE_UPDATE_HEAD" POST_HEAD="$POST_SYNC_HEAD" EFF_TAG="$EFFECTIVE_TAG" \
  SYNC_STATE="$SYNC_STATE" REBUILD_MODE="$REBUILD_MODE" RESTART_RESULT="$RESTART_RESULT" \
  PUSH_RESULT="$PUSH_RESULT" BUNDLE_SHA="$BUNDLE_SHA" HTML_SHA="$HTML_SHA" \
  QUALIFYING_ONLY="$QUALIFYING_ONLY" QUALIFYING_VERDICT="$QUALIFYING_VERDICT" \
  REMOTE_TAG_EXISTS="$REMOTE_TAG_EXISTS" \
  STEP_TARGET="$STEP_TARGET" ENV_KIND="$ENV_KIND" node -e '
    const fs = require("fs");
    let prior = {};
    try { prior = JSON.parse(fs.readFileSync(process.argv[1], "utf8")); } catch (_) {}
    const prevSteps = (prior && prior.steps) || {};
    const s1 = process.env.SYNC_STATE !== "SKIPPED" ? process.env.SYNC_STATE : (prevSteps.step1_fetchSyncSnapshot || "SKIPPED");
    const s2 = process.env.REBUILD_MODE !== "SKIPPED" ? process.env.REBUILD_MODE : (prevSteps.step2_rebuildVerifyBundle || "SKIPPED");
    const s3 = process.env.RESTART_RESULT !== "SKIPPED" ? process.env.RESTART_RESULT : (prevSteps.step3_activateRestartSync || "SKIPPED");
    const prevCommit = (process.env.STEP_TARGET === "all" || process.env.STEP_TARGET === "1" || !prior.previousCommit)
      ? process.env.PREV_HEAD
      : prior.previousCommit;
    const out = {
      schema: "L-EEG-3STEP-AUTO-UPDATE-v1",
      ok: true,
      completedAt: new Date().toISOString(),
      environment: process.env.ENV_KIND,
      stepTarget: process.env.STEP_TARGET,
      qualifyingOnly: process.env.QUALIFYING_ONLY === "1",
      qualifyingVerdict: process.env.QUALIFYING_VERDICT,
      remoteTagAlreadyPublished: process.env.REMOTE_TAG_EXISTS === "1",
      previousCommit: prevCommit,
      activeCommit: process.env.POST_HEAD,
      fastForwarded: prevCommit !== process.env.POST_HEAD,
      releaseTag: process.env.EFF_TAG,
      steps: {
        step1_fetchSyncSnapshot: s1,
        step2_rebuildVerifyBundle: s2,
        step3_activateRestartSync: s3
      },
      deployResult: process.env.PUSH_RESULT,
      artifacts: {
        bundlePath: "dist/l-eeg-personal-release-bundle.cjs",
        bundleSha256: process.env.BUNDLE_SHA,
        standaloneHtmlPath: "dist/l-eeg-personal-inlined.html",
        standaloneHtmlSha256: process.env.HTML_SHA
      },
      invariants: {
        zeroSecretPolicy: "ISA_02_PASS",
        unicircRestartCheck: "ISA_05_PASS",
        failstackRollbackReady: true
      }
    };
    fs.writeFileSync(process.argv[1], JSON.stringify(out, null, 2) + "\n");
  ' "$STATUS_JSON"

  cat <<EOF
================================================================================
 L-EEG-Personal 3-Step Auto-Updater — PASS
--------------------------------------------------------------------------------
 [1/3] Fetch & Sync     : ${SYNC_STATE} (${PRE_UPDATE_HEAD:0:7} -> ${POST_SYNC_HEAD:0:7})
 [2/3] Rebuild & Verify : ${REBUILD_MODE} (${EFFECTIVE_TAG})
 [3/3] Swap & Restart   : ${RESTART_RESULT} (${PUSH_RESULT})
 Bundle SHA-256         : ${BUNDLE_SHA:-N/A}
 Status Report          : ${STATUS_JSON}
================================================================================
EOF
}

if (( STOP_SERVER_CMD )); then
  stop_all_loopback_servers
  echo "[auto-update] Stopped active loopback servers on ${HOST}:${PORT}."
  exit 0
fi

if (( STATUS_ONLY )); then
  if [[ -f "$STATUS_JSON" ]]; then
    cat "$STATUS_JSON"
    exit 0
  else
    echo '{"schema":"L-EEG-3STEP-AUTO-UPDATE-v1","ok":false,"error":"no_update_status_recorded_yet"}'
    exit 1
  fi
fi

if (( ROLLBACK_CMD )); then
  CURRENT_STAGE="MANUAL_ROLLBACK"
  cd "$ROOT_DIR"
  restore_from_checkpoint "manual --rollback requested"
  exit $?
fi

if (( WATCH_INTERVAL > 0 )); then
  CYCLE=0
  while true; do
    CYCLE=$((CYCLE + 1))
    info "Starting watch cycle #${CYCLE} (interval=${WATCH_INTERVAL}s)..."
    if (( CYCLE > 1 )); then
      SKIP_IF_UNCHANGED=1
    fi
    run_single_cycle
    if (( MAX_WATCH_CYCLES > 0 && CYCLE >= MAX_WATCH_CYCLES )); then
      info "Completed ${CYCLE}/${MAX_WATCH_CYCLES} watch cycles."
      break
    fi
    sleep "$WATCH_INTERVAL"
  done
else
  run_single_cycle
fi
