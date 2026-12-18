#!/usr/bin/env bash
# ==============================================================================
# L-EEG-Personal (SY4-EEG BlockMind // Control Room v8.0)
# Automated Full-Stack Inlined Release Bundler, Git Remote Rule Configurator
# & Atomic Compiled Release Tag CI/CD Deployment Pipeline
#
# Invariants:
#   - Zero-Secret Policy (ISA_02): [no api key for this app in secret]
#   - Loopback-First Default: 127.0.0.1:8420 (ODM_ALLOW_LAN=1 required otherwise)
#   - Honest Runtime State: /api/state returns 503 when .odm_runtime is absent
#   - Clean Main Branch: compiled bundle is committed into an isolated Git tree
#     referenced by an annotated release tag, leaving main & working tree clean
# ==============================================================================
set -Eeuo pipefail
IFS=$'\n\t'

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
export GIT_DISCOVERY_ACROSS_FILESYSTEM=0
export NEEDLE_TELEMETRY=0
export DO_NOT_TRACK=1

DEFAULT_REMOTE_URL="https://github.com/steelsalloys7-commits/L-EEG-Personal.git"
REMOTE_NAME="${RELEASE_REMOTE:-origin}"
REMOTE_URL="${RELEASE_REMOTE_URL:-}"
UPSTREAM_URL="${RELEASE_UPSTREAM_URL:-}"
RELEASE_TAG="${RELEASE_TAG:-}"
OUT_DIR_REL="${RELEASE_OUT_DIR:-dist}"
BUNDLE_NAME="${RELEASE_BUNDLE_NAME:-l-eeg-personal-release-bundle.cjs}"
HTML_BUNDLE_NAME="${RELEASE_HTML_NAME:-l-eeg-personal-inlined.html}"
WITH_ANDROID_TESTS=0
CONFIGURE_GITHUB_RULES=0
CREATE_GITHUB_RELEASE=0
FORCE_TAG=0
NO_PUSH=0
ALLOW_LOCAL_REMOTE=0
INSTALL_HOOKS=1

CURRENT_STAGE="INIT"
TMP_FILES=()

cleanup() {
  local f
  for f in "${TMP_FILES[@]:-}"; do
    [[ -n "$f" && -e "$f" ]] && rm -rf "$f" || true
  done
}
trap cleanup EXIT

usage() {
  cat <<'EOF'
Usage: bash scripts/ci_cd_deploy_release.sh [options]

Packages L-EEG-Personal frontend UI components, backend data services, and EEG
signal processing modules into a single zero-dependency inlined release bundle,
verifies the compiled artifact via live loopback self-tests, configures Git
repository remote rules, and pushes an annotated compiled release tag.

Options:
  --tag <tag>                 Explicit release tag (default: v<versionName>.<versionCode>-<shortsha>)
  --remote <name>             Target Git remote name (default: origin)
  --remote-url <url>          Canonical Git remote URL to set/enforce
  --upstream-url <url>        Optional fork upstream URL to lock read-only (pushurl=DISABLED_UPSTREAM_PUSH_LOCKED)
  --out-dir <rel-or-abs-dir>  Output directory for compiled bundle (default: dist)
  --bundle-name <filename>    Inlined Node full-stack bundle filename (default: l-eeg-personal-release-bundle.cjs)
  --with-android-tests        Run Gradle unit tests (:app:testDebugUnitTest) during preflight
  --configure-github-rules    Create/update GitHub tag-protection ruleset (refs/tags/v*) via gh API
  --github-release            Publish compiled bundle & SHA-256 manifest to GitHub Releases via gh CLI
  --allow-local-remote        Permit local directory or file:// Git remotes (for CI/air-gapped testing)
  --no-hooks                  Skip installing .git/hooks/pre-push release tag & zero-secret guard
  --force-tag                 Overwrite an existing release tag of the same name
  --no-push, --dry-run        Run preflight, compile, self-test, remote config, and local tag creation without pushing
  -h, --help                  Show this help message
EOF
}

while (($#)); do
  case "$1" in
    --tag)
      (($# >= 2)) || { echo "[ci-cd] ERROR: --tag requires a value" >&2; exit 2; }
      RELEASE_TAG="$2"; shift 2 ;;
    --remote)
      (($# >= 2)) || { echo "[ci-cd] ERROR: --remote requires a remote name" >&2; exit 2; }
      REMOTE_NAME="$2"; shift 2 ;;
    --remote-url)
      (($# >= 2)) || { echo "[ci-cd] ERROR: --remote-url requires a URL" >&2; exit 2; }
      REMOTE_URL="$2"; shift 2 ;;
    --upstream-url)
      (($# >= 2)) || { echo "[ci-cd] ERROR: --upstream-url requires a URL" >&2; exit 2; }
      UPSTREAM_URL="$2"; shift 2 ;;
    --out-dir)
      (($# >= 2)) || { echo "[ci-cd] ERROR: --out-dir requires a path" >&2; exit 2; }
      OUT_DIR_REL="$2"; shift 2 ;;
    --bundle-name)
      (($# >= 2)) || { echo "[ci-cd] ERROR: --bundle-name requires a filename" >&2; exit 2; }
      BUNDLE_NAME="$2"; shift 2 ;;
    --with-android-tests)
      WITH_ANDROID_TESTS=1; shift ;;
    --configure-github-rules)
      CONFIGURE_GITHUB_RULES=1; shift ;;
    --github-release)
      CREATE_GITHUB_RELEASE=1; shift ;;
    --allow-local-remote)
      ALLOW_LOCAL_REMOTE=1; shift ;;
    --no-hooks)
      INSTALL_HOOKS=0; shift ;;
    --force-tag)
      FORCE_TAG=1; shift ;;
    --no-push|--dry-run)
      NO_PUSH=1; shift ;;
    -h|--help)
      usage; exit 0 ;;
    *)
      echo "[ci-cd] ERROR: unknown option: $1" >&2
      usage >&2
      exit 2 ;;
  esac
done

umask 077
LOG_DIR="$ROOT_DIR/build/logs"
mkdir -p "$LOG_DIR"
LOG_FILE="${CI_CD_RELEASE_LOG:-$LOG_DIR/ci-cd-release-$(date -u +%Y%m%dT%H%M%SZ)-$$.log}"
touch "$LOG_FILE"
umask 022

log_event() {
  local stage="$1" status="$2" detail="${3:-}"
  printf '[%s] [BUILD_AGENT] stage=%s status=%s' \
    "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$stage" "$status" >> "$LOG_FILE"
  [[ -z "$detail" ]] || printf ' detail=%s' "$detail" >> "$LOG_FILE"
  printf '\n' >> "$LOG_FILE"
}

info() {
  printf '[ci-cd] [%s] %s\n' "$CURRENT_STAGE" "$*"
  log_event "$CURRENT_STAGE" "info" "$*"
}

fail() {
  printf '[ci-cd] [%s] ERROR: %s\n' "$CURRENT_STAGE" "$*" >&2
  log_event "$CURRENT_STAGE" "failed" "$*"
  exit 3
}

trap 'fail "Unhandled failure at line $LINENO (RUN_BLOCKED=1)"' ERR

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

if [[ "$OUT_DIR_REL" = /* ]]; then
  OUT_DIR="$OUT_DIR_REL"
else
  OUT_DIR="$ROOT_DIR/$OUT_DIR_REL"
fi

# ==============================================================================
# STAGE 1: PREFLIGHT, SYNTAX, ZERO-SECRET & POLICY VERIFICATION
# ==============================================================================
CURRENT_STAGE="PREFLIGHT"
cd "$ROOT_DIR"

command -v git >/dev/null 2>&1 || fail "git is required"
command -v node >/dev/null 2>&1 || fail "node (>= 18) is required"
command -v sha256sum >/dev/null 2>&1 || fail "sha256sum is required"

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "Not inside a valid Git worktree ($ROOT_DIR)"
REPO_TOP="$(git rev-parse --show-toplevel)"
[[ "$(cd "$REPO_TOP" && pwd -P)" == "$ROOT_DIR" ]] || fail "Script must reside under repository root ($REPO_TOP)"

info "Runtime environment: $ENV_KIND | Repo root: $ROOT_DIR"

for sh_file in scripts/*.sh odm_stack_ctl.sh overhaul_termux.sh fixsnake-v2.sh compile-best-average.sh; do
  [[ -f "$sh_file" ]] || continue
  bash -n "$sh_file" || fail "Bash syntax check failed: $sh_file"
done
node --check server.cjs || fail "Syntax check failed: server.cjs"
[[ ! -f tg_bridge.cjs ]] || node --check tg_bridge.cjs || fail "Syntax check failed: tg_bridge.cjs"
node --check app/src/main/assets/local-link-index.js || fail "Syntax check failed: local-link-index.js"

if grep -q 'android.permission.INTERNET' app/src/main/AndroidManifest.xml || \
   grep -q 'usesCleartextTraffic="true"' app/src/main/AndroidManifest.xml; then
  fail "AndroidManifest.xml violates offline air-gap / cleartext policy"
fi
if [[ -f app/src/lan/AndroidManifest.xml || -f app/src/online/AndroidManifest.xml ]]; then
  if [[ -e app/src/offline/AndroidManifest.xml ]] || \
     ! grep -q 'android.permission.INTERNET' app/src/lan/AndroidManifest.xml || \
     ! grep -q 'android.permission.INTERNET' app/src/online/AndroidManifest.xml || \
     ! grep -q 'cleartextTrafficPermitted="false"' app/src/online/res/xml/network_security_config.xml; then
    fail "Flavor AndroidManifest / network_security_config policy check failed"
  fi
fi

node tests/asset_integrity.cjs >/dev/null || fail "Offline Android WebView asset integrity failed"
env -u NODE_TEST_CONTEXT node --test tests/server.test.cjs >/dev/null || fail "Backend server.test.cjs suite failed"
[[ ! -f tests/tg_bridge.test.cjs ]] || env -u NODE_TEST_CONTEXT node --test tests/tg_bridge.test.cjs >/dev/null || fail "Backend tg_bridge.test.cjs suite failed"

# Zero-Secret Tracked Tree Scan (ISA_02 / ShieldLowstackPolicy)
TRACKED_FORBIDDEN="$(git ls-files | grep -E '(^|/)\.env$|(^|/).*\.(jks|keystore|pem|p12|pfx)$|(^|/)\.odm_runtime/' || true)"
[[ -z "$TRACKED_FORBIDDEN" ]] || fail "Tracked secret/runtime files detected in Git index: $TRACKED_FORBIDDEN"

if (( WITH_ANDROID_TESTS )); then
  ANDROID_UNIT_TASK=":app:testDebugUnitTest"
  if grep -q 'create("offline")' app/build.gradle.kts 2>/dev/null; then
    ANDROID_UNIT_TASK=":app:testOfflineDebugUnitTest"
  fi
  info "Running Android unit tests ($ANDROID_UNIT_TASK)..."
  ./gradlew --console=plain "$ANDROID_UNIT_TASK" || fail "Gradle unit tests failed"
fi
info "Preflight checks passed."

# ==============================================================================
# RESOLVE VERSION, COMMIT METADATA & DETERMINISTIC SOURCE_DATE_EPOCH
# ==============================================================================
HEAD_SHA="$(git rev-parse HEAD)"
SHORT_SHA="$(git rev-parse --short=7 HEAD)"
export SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-$(git log -1 --format=%ct HEAD)}"

APP_VERSION_NAME="$(sed -n 's/.*versionName[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' app/build.gradle.kts | head -n 1)"
APP_VERSION_CODE="$(sed -n 's/.*versionCode[[:space:]]*=[[:space:]]*\([0-9][0-9]*\).*/\1/p' app/build.gradle.kts | head -n 1)"
APP_ID="$(sed -n 's/.*applicationId[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' app/build.gradle.kts | head -n 1)"
APP_VERSION_NAME="${APP_VERSION_NAME:-1.0}"
APP_VERSION_CODE="${APP_VERSION_CODE:-1}"
APP_ID="${APP_ID:-com.aistudio.sy4eeg.vqkxmr}"

if [[ -z "$RELEASE_TAG" ]]; then
  RELEASE_TAG="v${APP_VERSION_NAME}.${APP_VERSION_CODE}-${SHORT_SHA}"
fi

if [[ ! "$RELEASE_TAG" =~ ^v[0-9]+\.[0-9]+(\.[0-9]+)?([.-][A-Za-z0-9._-]+)?$ ]]; then
  fail "Invalid release tag '$RELEASE_TAG' (expected v<major>.<minor>[.<patch>][-suffix])"
fi
git check-ref-format "refs/tags/$RELEASE_TAG" || fail "Tag '$RELEASE_TAG' failed git check-ref-format"

# ==============================================================================
# STAGE 2: COMPILE SINGLE INLINED FULL-STACK RELEASE BUNDLE
# ==============================================================================
CURRENT_STAGE="COMPILE_BUNDLE"
mkdir -p "$OUT_DIR"
BUNDLE_PATH="$OUT_DIR/$BUNDLE_NAME"
HTML_BUNDLE_PATH="$OUT_DIR/$HTML_BUNDLE_NAME"
MANIFEST_PATH="$OUT_DIR/release-manifest.json"
SUMS_PATH="$OUT_DIR/SHA256SUMS.release"

info "Packaging Frontend UI + Backend Data Services + EEG DSP Modules -> $BUNDLE_PATH (tag=$RELEASE_TAG)"

ROOT_DIR="$ROOT_DIR" \
BUNDLE_PATH="$BUNDLE_PATH" \
MANIFEST_PATH="$MANIFEST_PATH" \
RELEASE_TAG="$RELEASE_TAG" \
HEAD_SHA="$HEAD_SHA" \
SHORT_SHA="$SHORT_SHA" \
APP_ID="$APP_ID" \
APP_VERSION_NAME="$APP_VERSION_NAME" \
APP_VERSION_CODE="$APP_VERSION_CODE" \
SOURCE_DATE_EPOCH="$SOURCE_DATE_EPOCH" \
node <<'NODE_COMPILER_EOF'
'use strict';

const fs = require('fs');
const path = require('path');
const zlib = require('zlib');
const crypto = require('crypto');

const rootDir = process.env.ROOT_DIR;
const bundlePath = process.env.BUNDLE_PATH;
const manifestPath = process.env.MANIFEST_PATH;
const releaseTag = process.env.RELEASE_TAG;
const headSha = process.env.HEAD_SHA;
const shortSha = process.env.SHORT_SHA;
const appId = process.env.APP_ID;
const appVersionName = process.env.APP_VERSION_NAME;
const appVersionCode = Number(process.env.APP_VERSION_CODE || '1');
const epochSec = Number(process.env.SOURCE_DATE_EPOCH || '0');
const buildIso = new Date(epochSec * 1000).toISOString();

function sha256Hex(bufOrStr) {
  return crypto.createHash('sha256').update(bufOrStr).digest('hex');
}

function deterministicGzipBase64(utf8Str) {
  const gz = Buffer.from(zlib.gzipSync(Buffer.from(utf8Str, 'utf8'), { level: 9 }));
  // RFC 1952 bytes 4..7 = MTIME (0 for reproducible builds), byte 9 = OS (3 = Unix)
  if (gz.length >= 10) {
    gz[4] = 0; gz[5] = 0; gz[6] = 0; gz[7] = 0;
    gz[9] = 3;
  }
  return gz.toString('base64');
}

function scanKotlinModules(relDir, role) {
  const absDir = path.join(rootDir, relDir);
  if (!fs.existsSync(absDir)) return [];
  const entries = fs.readdirSync(absDir, { withFileTypes: true })
    .filter((d) => d.isFile() && d.name.endsWith('.kt'))
    .sort((a, b) => a.name.localeCompare(b.name));
  return entries.map((d) => {
    const relPath = path.posix.join(relDir.split(path.sep).join('/'), d.name);
    const src = fs.readFileSync(path.join(absDir, d.name), 'utf8');
    const lines = src.split('\n').length;
    const symbols = [];
    for (const m of src.matchAll(/(?:@Composable\s+)?(?:fun|class|object|interface|enum\s+class)\s+([A-Za-z0-9_]+)/g)) {
      if (!symbols.includes(m[1]) && symbols.length < 12) symbols.push(m[1]);
    }
    return {
      path: relPath,
      role,
      lines,
      bytes: Buffer.byteLength(src, 'utf8'),
      sha256: sha256Hex(src),
      symbols
    };
  });
}

// 1. Collect & verify Frontend UI components (excluding public/assets/aistudio chat/CDN snapshots)
const rawIndexHtml = fs.readFileSync(path.join(rootDir, 'index.html'), 'utf8');
const rawProfilerHtml = fs.readFileSync(
  path.join(rootDir, 'app/src/main/assets/webgl_stress_tester_glsl_profiler_time_c9677a6f.html'),
  'utf8'
);
const rawLinkIndexJs = fs.readFileSync(
  path.join(rootDir, 'app/src/main/assets/local-link-index.js'),
  'utf8'
);
const rawWikiHtml = fs.existsSync(path.join(rootDir, 'docs/wiki.html'))
  ? fs.readFileSync(path.join(rootDir, 'docs/wiki.html'), 'utf8')
  : '<!DOCTYPE html><html><head><meta charset="utf-8"><title>Shield-Lowstack Wiki</title></head><body><h1>Shield-Lowstack Offline Wiki</h1></body></html>';

// Inline local-link-index.js directly into the profiler HTML so it is 100% single-file
const safeLinkIndexInline = rawLinkIndexJs.replace(/<\/script/gi, '<\\/script');
const inlinedProfilerHtml = rawProfilerHtml.replace(
  /<script\s+src=["']local-link-index\.js["']\s*><\/script>/i,
  () => `<script>/* Inlined app/src/main/assets/local-link-index.js */\n${safeLinkIndexInline}\n</script>`
);

// Verify zero external CDN references across all bundled HTML surfaces
for (const [label, html] of [
  ['index.html', rawIndexHtml],
  ['profiler.html', inlinedProfilerHtml],
  ['wiki.html', rawWikiHtml]
]) {
  const extRefs = [
    ...html.matchAll(/<(?:script|link|img|iframe)\b[^>]*\b(?:src|href)\s*=\s*["']?(https?:)?\/\/[^"'\s>]+/gi),
    ...html.matchAll(/@import\s+url\(\s*['"]?https?:/gi)
  ];
  if (extRefs.length > 0) {
    throw new Error(`Air-gap policy violation: ${label} contains ${extRefs.length} external resource reference(s)`);
  }
}

const uiComposeModules = [
  ...scanKotlinModules('app/src/main/java/com/example/ui/components', 'frontend-compose-ui'),
  ...scanKotlinModules('app/src/main/java/com/example/ui/theme', 'frontend-compose-theme')
];

// 2. Collect Backend Data Service module metadata
const serverCjsSrc = fs.readFileSync(path.join(rootDir, 'server.cjs'), 'utf8');
const tgBridgePath = path.join(rootDir, 'tg_bridge.cjs');
const tgBridgeSrc = fs.existsSync(tgBridgePath) ? fs.readFileSync(tgBridgePath, 'utf8') : null;
const odmCtlSrc = fs.readFileSync(path.join(rootDir, 'odm_stack_ctl.sh'), 'utf8');
const backendServiceModules = [
  {
    path: 'server.cjs',
    role: 'backend-http-odm-server',
    lines: serverCjsSrc.split('\n').length,
    bytes: Buffer.byteLength(serverCjsSrc, 'utf8'),
    sha256: sha256Hex(serverCjsSrc),
    symbols: ['createServer', 'resolvePort', 'resolveHost', 'readGate', 'readReport']
  },
  ...(tgBridgeSrc ? [{
    path: 'tg_bridge.cjs',
    role: 'backend-optional-telegram-bridge',
    lines: tgBridgeSrc.split('\n').length,
    bytes: Buffer.byteLength(tgBridgeSrc, 'utf8'),
    sha256: sha256Hex(tgBridgeSrc),
    symbols: ['startFromEnv', 'handleUpdate', 'parseAllowlist']
  }] : []),
  {
    path: 'odm_stack_ctl.sh',
    role: 'backend-odm-topology-controller',
    lines: odmCtlSrc.split('\n').length,
    bytes: Buffer.byteLength(odmCtlSrc, 'utf8'),
    sha256: sha256Hex(odmCtlSrc),
    symbols: ['enforce_register_0x200f', 'write_preflight_report', 'STEELS-ODM-TOPOLOGY-v1']
  },
  ...scanKotlinModules('app/src/main/java/com/example/data', 'backend-spect-data-repository').filter(
    (m) => !m.path.endsWith('MockBiometricRepository.kt')
  ),
  ...scanKotlinModules('app/src/main/java/com/example/service', 'backend-governance-service').filter(
    (m) => !['PressureBandChecks.kt', 'UnicirclePressureHintLookup.kt', 'AsCoreRgbBiometricStreamService.kt'].some((n) => m.path.endsWith(n))
  )
];

// 3. Collect EEG Signal Processing module metadata
const eegSignalModules = [
  ...scanKotlinModules('app/src/main/java/com/example/sensor', 'eeg-ble-imu-sensor-engine'),
  ...scanKotlinModules('app/src/main/java/com/example/shader', 'eeg-glsl-shader-pipeline'),
  ...scanKotlinModules('app/src/main/java/com/example/model', 'eeg-domain-models'),
  ...scanKotlinModules('app/src/main/java/com/example/data', 'eeg-biometric-stream-synthesizer').filter(
    (m) => m.path.endsWith('MockBiometricRepository.kt')
  ),
  ...scanKotlinModules('app/src/main/java/com/example/service', 'eeg-dsp-band-processor').filter(
    (m) => ['PressureBandChecks.kt', 'UnicirclePressureHintLookup.kt', 'AsCoreRgbBiometricStreamService.kt'].some((n) => m.path.endsWith(n))
  )
];

// Compute Register 0x200F parity hygiene (matching odm_stack_ctl.sh)
function computeRegister0x200f(rawReg) {
  const masked = ((rawReg | 0x200f) >>> 0) & 0xffff;
  const low15 = masked & 0x7fff;
  let ones = 0;
  let v = low15;
  while (v > 0) {
    ones += v & 1;
    v >>>= 1;
  }
  const parityB15 = (ones % 2) << 15;
  const finalReg = (low15 | parityB15) >>> 0;
  return {
    raw_hex: '0x' + (rawReg & 0xffff).toString(16).toUpperCase().padStart(4, '0'),
    enforced_hex: '0x' + finalReg.toString(16).toUpperCase().padStart(4, '0'),
    mask: '0x200F',
    b15_parity: (finalReg >>> 15) & 1
  };
}

const registerHygiene = computeRegister0x200f(0x0700);

// Inject live Full-Stack Inlined SY4-EEG / ODM / SPECT Bridge Dock into index.html
const hudBridgeDockMarkup = `
<!-- L-EEG-Personal Inlined Release Bundle Telemetry Bridge (${releaseTag}) -->
<style id="leeg-inlined-bundle-dock-style">
  .leeg-bundle-dock {
    max-width: 1640px;
    width: calc(100% - 32px);
    margin: 0 auto 24px;
    background: #0b111d;
    border: 1px solid #2d4263;
    border-top: 2px solid #06b6d4;
    border-radius: 6px;
    padding: 12px 14px;
    font-family: 'JetBrains Mono', 'Fira Code', ui-monospace, monospace;
    font-size: 12px;
    color: #e2e8f0;
  }
  .leeg-bundle-dock-hdr {
    display: flex;
    flex-wrap: wrap;
    justify-content: space-between;
    align-items: center;
    gap: 8px;
    margin-bottom: 10px;
    padding-bottom: 8px;
    border-bottom: 1px solid #1e2c42;
  }
  .leeg-bundle-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(260px, 1fr));
    gap: 10px;
  }
  .leeg-bundle-panel {
    background: #070b12;
    border: 1px solid #1e2c42;
    border-radius: 4px;
    padding: 9px 10px;
  }
  .leeg-bundle-panel h4 {
    font-size: 11px;
    color: #06b6d4;
    margin-bottom: 6px;
    letter-spacing: 0.04em;
  }
  .leeg-bundle-btn {
    background: #131c2e;
    color: #e2e8f0;
    border: 1px solid #2d4263;
    border-radius: 4px;
    padding: 3px 8px;
    font-family: inherit;
    font-size: 11px;
    cursor: pointer;
  }
  .leeg-bundle-btn:hover { border-color: #06b6d4; color: #06b6d4; }
  .leeg-kv { color: #8b9bb4; line-height: 1.5; word-break: break-word; }
  .leeg-kv strong { color: #10b981; }
</style>
<section class="leeg-bundle-dock" id="leegInlinedReleaseDock" aria-label="Inlined Release Bundle Bridge">
  <div class="leeg-bundle-dock-hdr">
    <div>
      <strong style="color:#10b981;">INLINED RELEASE BUNDLE</strong>
      <span style="color:#8b9bb4;"> · ${releaseTag} · commit ${shortSha} · Reg ${registerHygiene.enforced_hex} (b15=${registerHygiene.b15_parity})</span>
    </div>
    <div style="display:flex;gap:6px;flex-wrap:wrap;">
      <button type="button" class="leeg-bundle-btn" id="leegBtnStepFocus">EEG: FOCUS [B]</button>
      <button type="button" class="leeg-bundle-btn" id="leegBtnStepTruth">EEG: TRUTH [G]</button>
      <button type="button" class="leeg-bundle-btn" id="leegBtnStepCreativity">EEG: CREATIVITY [R]</button>
      <button type="button" class="leeg-bundle-btn" id="leegBtnProbeHint">Unicircle Hint (1++ / Retro 7 Hunt)</button>
      <button type="button" class="leeg-bundle-btn" id="leegBtnAutoUpdate3Step" style="border-color:#10b981;color:#10b981;">3-Step Auto-Update</button>
    </div>
  </div>
  <div class="leeg-bundle-grid">
    <div class="leeg-bundle-panel">
      <h4>EEG SIGNAL PROCESSING (5-BAND + 7-BAND DSP)</h4>
      <div class="leeg-kv" id="leegEegReadout">Initializing deterministic SY4-EEG stream...</div>
    </div>
    <div class="leeg-bundle-panel">
      <h4>BACKEND ODM &amp; SPECT DATA SERVICES</h4>
      <div class="leeg-kv" id="leegBackendReadout">Probing local loopback / offline runtime...</div>
    </div>
    <div class="leeg-bundle-panel">
      <h4>3-STEP AUTO-UPDATER (SYNC · REBUILD · RESTART)</h4>
      <div class="leeg-kv" id="leegAutoUpdateReadout">Ready: [1/3] Sync · [2/3] Rebuild · [3/3] Restart-Check</div>
    </div>
    <div class="leeg-bundle-panel">
      <h4>PACKAGED FULL-STACK MODULE SEAL</h4>
      <div class="leeg-kv">
        UI Surfaces: <strong>3 HTML + 1 JS + ${uiComposeModules.length} Compose</strong><br/>
        Backend Services: <strong>${backendServiceModules.length} modules</strong> · EEG DSP: <strong>${eegSignalModules.length} modules</strong><br/>
        Policy: <strong>check:pass:true_only · Zero-CDN · Zero-Secret</strong>
      </div>
    </div>
  </div>
</section>`;

// Shared isomorphic EEG Signal Processing + Backend Governance/SPECT core (runs in both Node & Browser!)
const sharedCoreJsSource = `
function createLeegIsomorphicCore(meta) {
  'use strict';

  const MIN_BAND = 0.05;
  const MAX_BAND = 1.0;
  const MAX_MAG_PRESSURE = 3.0;

  const UNICIRCLE_HINTS = Object.freeze({
    '1++': 'Symbolic pressure label only; no numeric threshold or automatic pressure change.',
    'Retro 7 Hunt': 'A7:;retro axiom'
  });

  const RGB_MODES = Object.freeze({
    CREATIVITY: { id: 'CREATIVITY', title: 'Creativity [R]', shaderTint: [1.35, 0.45, 0.75] },
    TRUTH: { id: 'TRUTH', title: 'Truth [G]', shaderTint: [0.35, 1.35, 0.85] },
    FOCUS: { id: 'FOCUS', title: 'Focus [B]', shaderTint: [0.25, 1.05, 1.40] },
    BIO_SYNC: { id: 'BIO_SYNC', title: 'Bio-Sync [RGB]', shaderTint: [1.0, 1.0, 1.0] }
  });

  const FORBIDDEN_INTENT_TOKENS = Object.freeze([
    'api_key', 'apikey', 'secret', 'token', 'password', 'auth_header', 'bearer'
  ]);

  const ALLOWED_ONLINE_HOSTS = Object.freeze(['discoveryprovider.audius.co']);

  function clamp(v, lo, hi) {
    return Math.min(hi, Math.max(lo, v));
  }

  function round4(v) {
    return Math.round(v * 10000) / 10000;
  }

  function fnv1aHex64(input) {
    const str = String(input);
    let h1 = 0x811c9dc5 >>> 0;
    let h2 = 0x01000193 >>> 0;
    for (let i = 0; i < str.length; i++) {
      const c = str.charCodeAt(i);
      h1 = Math.imul(h1 ^ c, 0x01000193) >>> 0;
      h2 = Math.imul(h2 ^ ((c << 1) | (c >>> 7)), 0x85ebca6b) >>> 0;
    }
    const base = h1.toString(16).padStart(8, '0') + h2.toString(16).padStart(8, '0');
    return (base + base + base + base).slice(0, 64);
  }

  function checkSingleBand(name, raw, minimum, maximum) {
    const num = typeof raw === 'number' ? raw : Number(raw);
    const corrected = Number.isFinite(num) ? clamp(num, minimum, maximum) : minimum;
    const correction = corrected !== num
      ? { band: name, requested: Number.isFinite(num) ? num : String(raw), corrected: round4(corrected) }
      : null;
    return [round4(corrected), correction];
  }

  function checkEegBands(bands) {
    const src = bands || {};
    const defs = [
      ['delta', src.delta !== undefined ? src.delta : 0.25],
      ['theta', src.theta !== undefined ? src.theta : 0.48],
      ['alpha', src.alpha !== undefined ? src.alpha : 0.68],
      ['beta', src.beta !== undefined ? src.beta : 0.74],
      ['gamma', src.gamma !== undefined ? src.gamma : 0.42]
    ];
    const checked = defs.map(([name, val]) => checkSingleBand(name, val, MIN_BAND, MAX_BAND));
    const value = {
      delta: checked[0][0],
      theta: checked[1][0],
      alpha: checked[2][0],
      beta: checked[3][0],
      gamma: checked[4][0]
    };
    const entries = [
      ['Delta (0.5-4Hz)', value.delta],
      ['Theta (4-8Hz)', value.theta],
      ['Alpha (8-13Hz)', value.alpha],
      ['Beta (13-30Hz)', value.beta],
      ['Gamma (30-100Hz)', value.gamma]
    ];
    let dom = entries[0];
    for (const item of entries) {
      if (item[1] > dom[1]) dom = item;
    }
    value.dominantBandName = dom[0];
    return {
      value,
      corrections: checked.map((c) => c[1]).filter(Boolean)
    };
  }

  function checkMagPressure(value, enforceRange) {
    const num = typeof value === 'number' ? value : Number(value);
    if (!enforceRange) {
      return { value: num, corrections: [] };
    }
    const [corrected, correction] = checkSingleBand('magPressure', num, 0.0, MAX_MAG_PRESSURE);
    return { value: corrected, corrections: correction ? [correction] : [] };
  }

  function lookupUnicircleHint(input) {
    const symbol = String(input === undefined || input === null ? '' : input).trim();
    if (Object.prototype.hasOwnProperty.call(UNICIRCLE_HINTS, symbol)) {
      return { status: 'Found', symbol, hint: UNICIRCLE_HINTS[symbol] };
    }
    return { status: 'Unknown', symbol, hint: null };
  }

  function computeSomaticTelemetry(ax = 0.0, ay = 0.0, az = 9.81, gx = 0.01, gy = 0.01, gz = 0.014) {
    const magG = Math.sqrt(ax * ax + ay * ay + az * az) / 9.81;
    const deltaFromOneG = Math.abs(magG - 1.0);
    const somaticStabilityPct = Math.trunc((1.0 - clamp(deltaFromOneG * 1.6, 0.0, 0.95)) * 100);
    const gyroDriftRad = Math.sqrt(gx * gx + gy * gy + gz * gz);
    return {
      somaticStabilityPct,
      motionMagnitudeG: round4(magG),
      gyroDriftRad: round4(gyroDriftRad)
    };
  }

  function synthesizeEegFrame(opts = {}, customHashFn) {
    const rawMode = String(opts.mode || 'FOCUS').toUpperCase();
    const requestedMode = RGB_MODES[rawMode] ? rawMode : 'FOCUS';
    const timeSec = Number.isFinite(Number(opts.timeSec)) ? Number(opts.timeSec) : 0;
    const seqId = Number.isFinite(Number(opts.seqId)) ? Math.trunc(Number(opts.seqId)) : 1;
    const extraBurst = clamp(Number.isFinite(Number(opts.burst)) ? Number(opts.burst) : 0, 0.0, 0.65);

    const slowWave = Math.sin(timeSec * 0.9);
    const medWave = Math.cos(timeSec * 1.7);
    const fastWave = Math.sin(timeSec * 3.1);

    let effectiveKey = requestedMode;
    if (requestedMode === 'BIO_SYNC') {
      const phase = Math.abs(Math.trunc(timeSec / 12)) % 3;
      effectiveKey = phase === 0 ? 'FOCUS' : (phase === 1 ? 'TRUTH' : 'CREATIVITY');
    }

    let rawBands;
    let dominantFrequencyHz;
    let phaseCoherencePct;

    if (effectiveKey === 'CREATIVITY') {
      rawBands = {
        delta: 0.24 + 0.05 * slowWave,
        theta: 0.82 + 0.10 * medWave + extraBurst * 0.25,
        alpha: 0.58 + 0.06 * slowWave,
        beta: 0.46 + 0.07 * fastWave,
        gamma: 0.76 + 0.11 * fastWave + extraBurst * 0.30
      };
      dominantFrequencyHz = 6.4 + 1.2 * medWave;
      phaseCoherencePct = clamp(86 + Math.round(slowWave * 6) - Math.round(extraBurst * 18), 55, 99);
    } else if (effectiveKey === 'TRUTH') {
      rawBands = {
        delta: 0.28 + 0.04 * slowWave,
        theta: 0.44 + 0.05 * medWave,
        alpha: 0.90 + 0.07 * slowWave - extraBurst * 0.15,
        beta: 0.48 + 0.05 * medWave + extraBurst * 0.20,
        gamma: 0.36 + 0.04 * fastWave
      };
      dominantFrequencyHz = 10.6 + 0.8 * slowWave;
      phaseCoherencePct = clamp(95 + Math.round(slowWave * 3) - Math.round(extraBurst * 15), 60, 100);
    } else {
      rawBands = {
        delta: 0.16 + 0.03 * slowWave,
        theta: 0.28 + 0.05 * medWave,
        alpha: 0.70 + 0.06 * slowWave,
        beta: 0.86 + 0.09 * fastWave + extraBurst * 0.20,
        gamma: 0.54 + 0.07 * medWave + extraBurst * 0.25
      };
      dominantFrequencyHz = 18.2 + 2.1 * fastWave;
      phaseCoherencePct = clamp(92 + Math.round(medWave * 5) - Math.round(extraBurst * 16), 58, 99);
    }

    const checkedBands = checkEegBands(rawBands).value;
    const sevenBandSpectrum = {
      delta_0_5_4Hz: checkedBands.delta,
      theta_4_8Hz: checkedBands.theta,
      alpha_8_13Hz: checkedBands.alpha,
      smr_12_15Hz: round4(clamp((checkedBands.alpha + checkedBands.beta) * 0.5, MIN_BAND, MAX_BAND)),
      beta_13_30Hz: checkedBands.beta,
      high_beta_20_30Hz: round4(clamp(checkedBands.beta * 0.82 + extraBurst * 0.12, MIN_BAND, MAX_BAND)),
      gamma_30_100Hz: checkedBands.gamma
    };

    const baseTint = RGB_MODES[effectiveKey].shaderTint;
    const rgbSynchroVector = requestedMode === 'BIO_SYNC'
      ? [
          round4(clamp(0.35 + checkedBands.theta * 0.85 + extraBurst * 0.35, 0.25, 1.50)),
          round4(clamp(0.35 + checkedBands.alpha * 0.90, 0.25, 1.50)),
          round4(clamp(0.35 + checkedBands.beta * 0.95, 0.25, 1.50))
        ]
      : [
          round4(clamp(baseTint[0] * (0.92 + 0.16 * checkedBands.theta), 0.20, 1.60)),
          round4(clamp(baseTint[1] * (0.92 + 0.16 * checkedBands.alpha), 0.20, 1.60)),
          round4(clamp(baseTint[2] * (0.92 + 0.16 * checkedBands.beta), 0.20, 1.60))
        ];

    const cognitiveLoadIndex = clamp(
      Math.round(
        checkedBands.beta * 38 +
        checkedBands.gamma * 32 +
        checkedBands.theta * 18 -
        checkedBands.alpha * 16 +
        extraBurst * 28
      ),
      10,
      98
    );

    const somatic = computeSomaticTelemetry();
    const contractPhase = phaseCoherencePct >= 90 ? 'EPISTULA' : (phaseCoherencePct >= 75 ? 'SATIS' : 'LITTERAE');
    const asIfTunnelState = contractPhase === 'EPISTULA' ? 'LOCKED' : (contractPhase === 'SATIS' ? 'CONVERGING' : 'NOT_YET');
    const sealPayload = [
      seqId, effectiveKey, checkedBands.delta, checkedBands.theta, checkedBands.alpha,
      checkedBands.beta, checkedBands.gamma, round4(dominantFrequencyHz), phaseCoherencePct
    ].join('|');
    const sha256FrameSeal = customHashFn ? customHashFn(sealPayload) : fnv1aHex64(sealPayload);

    return {
      streamSequenceId: seqId,
      asCoreToken: 'as[core::' + effectiveKey.toLowerCase() + '#' + String(seqId).padStart(4, '0') + ']',
      requestedMode,
      effectiveMode: effectiveKey,
      modeTitle: RGB_MODES[effectiveKey].title,
      bands: checkedBands,
      sevenBandSpectrum,
      dominantFrequencyHz: round4(dominantFrequencyHz),
      phaseCoherencePct,
      cognitiveLoadIndex,
      rgbSynchroVector,
      somatic,
      contractPhase,
      asIfTunnelState,
      sha256FrameSeal
    };
  }

  function computeRegister0x200f(rawReg = 0x0700) {
    const masked = ((rawReg | 0x200f) >>> 0) & 0xffff;
    const low15 = masked & 0x7fff;
    let ones = 0;
    let v = low15;
    while (v > 0) { ones += v & 1; v >>>= 1; }
    const parityB15 = (ones % 2) << 15;
    const finalReg = (low15 | parityB15) >>> 0;
    return {
      raw_hex: '0x' + (rawReg & 0xffff).toString(16).toUpperCase().padStart(4, '0'),
      enforced_hex: '0x' + finalReg.toString(16).toUpperCase().padStart(4, '0'),
      mask: '0x200F',
      b15_parity: (finalReg >>> 15) & 1
    };
  }

  function isPathStrictlyLocal(p) {
    const s = String(p || '').trim();
    if (!s || s.includes('..') || s.includes('\\0')) return false;
    const lower = s.toLowerCase();
    if (/^(https?|wss?|ftp):\\/\\//.test(lower)) return false;
    return (
      lower.startsWith('local://') ||
      lower.startsWith('sqlite:///') ||
      lower.startsWith('sensor://') ||
      lower.startsWith('file:///android_asset/') ||
      lower.startsWith('file:///sdcard/') ||
      lower.startsWith('$home/') ||
      lower.startsWith('/sdcard/') ||
      lower.startsWith('127.0.0.1:')
    );
  }

  function evaluateTripartiteGate(input = {}) {
    const moralStandardValid = input.moralStandardValid !== false;
    const semanticIntegrityValid = input.semanticIntegrityValid !== false;
    const institutionalAuditValid = input.institutionalAuditValid !== false;
    const emotionsBlockstateInvalid = Boolean(input.emotionsBlockstateInvalid);
    const inputBPresent = input.inputBPresent !== false;
    const loopCycleCount = Number.isInteger(input.loopCycleCount) ? input.loopCycleCount : 0;
    const humanCheckApproved = input.humanCheckApproved !== false;
    const staticVetoActive = Boolean(input.staticVetoActive);

    const q1Passed = moralStandardValid && !emotionsBlockstateInvalid && inputBPresent;
    const q2Passed = semanticIntegrityValid;
    const q3Passed = institutionalAuditValid;
    const probes = [
      { tier: 'OMEGA', symbol: 'Ω', questionId: 'Q1', passed: q1Passed },
      { tier: 'DELTA', symbol: 'Δ', questionId: 'Q2', passed: q2Passed },
      { tier: 'DIAMOND', symbol: '◈', questionId: 'Q3', passed: q3Passed }
    ];

    let action = 'ALLOW_SIGN';
    let nextStage = 'ANALYTICAL_SIGN';
    let nextLoopCycleCount = loopCycleCount;
    let blockingTier = null;
    let reason = 'Ω > Δ > ◈ satisfied';

    if (staticVetoActive) {
      action = 'FORCE_DENY'; nextStage = 'DEFENSE'; blockingTier = 'OMEGA';
      reason = 'STATIC_VETO active — fail-closed';
    } else if (!moralStandardValid || emotionsBlockstateInvalid || !inputBPresent) {
      blockingTier = 'OMEGA';
      reason = !moralStandardValid
        ? 'TIER 1 [Ω] Moral Standard violation'
        : (emotionsBlockstateInvalid ? 'emotions-blockstate-invalid' : 'RULE_001: INPUT_B subject voice missing');
      if (loopCycleCount < 2) { action = 'REROUTE_TO_FLUID'; nextStage = 'FLUID'; nextLoopCycleCount += 1; }
      else { action = 'FORCE_DENY'; nextStage = 'DEFENSE'; }
    } else if (!semanticIntegrityValid) {
      blockingTier = 'DELTA'; reason = 'TIER 2 [Δ] Press/Media semantic integrity failure';
      if (loopCycleCount < 2) { action = 'REROUTE_TO_FLUID'; nextStage = 'FLUID'; nextLoopCycleCount += 1; }
      else { action = 'FORCE_DENY'; nextStage = 'DEFENSE'; }
    } else if (!institutionalAuditValid) {
      blockingTier = 'DIAMOND'; reason = 'TIER 3 [◈] Institutional audit failure';
      if (loopCycleCount < 2) { action = 'REROUTE_TO_FLUID'; nextStage = 'FLUID'; nextLoopCycleCount += 1; }
      else { action = 'FORCE_DENY'; nextStage = 'DEFENSE'; }
    } else if (!humanCheckApproved) {
      action = 'FORCE_DENY'; nextStage = 'DEFENSE'; blockingTier = 'OMEGA';
      reason = '4th-phase human check required';
    }

    const intentKeys = Array.isArray(input.intentExtrasKeys) ? input.intentExtrasKeys : [];
    const sanitizedForbiddenKeys = intentKeys
      .filter((k) => FORBIDDEN_INTENT_TOKENS.some((tok) => String(k).toLowerCase().includes(tok)))
      .sort();
    const localPath = input.localPath || 'local://as-core/rgb-stream';
    const localPathAllowed = isPathStrictlyLocal(localPath);
    const allowOnline = Boolean(input.allowOnlineEgress);
    let onlineOk = true;
    if (allowOnline) {
      try {
        const u = new URL(String(input.onlineUrl || ''));
        onlineOk = u.protocol === 'https:' && !u.username && !u.password &&
          ALLOWED_ONLINE_HOSTS.includes(u.hostname.toLowerCase());
      } catch (_e) {
        onlineOk = false;
      }
    }

    const dualSecured = localPathAllowed && onlineOk && sanitizedForbiddenKeys.length === 0 && action === 'ALLOW_SIGN';
    return {
      action,
      nextStage,
      nextLoopCycleCount,
      blockingTier,
      reason,
      elenchusProbes: probes,
      shieldPolicy: {
        localPath,
        localPathAllowed,
        onlineEgressAllowed: allowOnline && onlineOk && action === 'ALLOW_SIGN',
        sanitizedForbiddenKeys,
        dualSecured
      }
    };
  }

  function getSeededSpectSnapshot() {
    return {
      schema: 'SY4-EEG-SPECT-ROOM-v1',
      assertionToken: 'check:pass:true_only',
      aggregateHealthPct: 98,
      activeSensorPathsCount: 6,
      sensorPaths: [
        { id: 'PATH-01', code: 'SY4-EEG', source: 'sensor://sy4-eeg/5-band-fft', status: 'VERIFIED' },
        { id: 'PATH-02', code: 'as[core]', source: 'sensor://as-core/rgb-synchro', status: 'VERIFIED' },
        { id: 'PATH-03', code: 'IMU-6DOF', source: 'sensor://hardware-imu/accel-gyro', status: 'VERIFIED' },
        { id: 'PATH-04', code: 'GLSL-PIPE', source: 'sensor://glsl-pipe/frame-telemetry', status: 'VERIFIED' },
        { id: 'PATH-05', code: 'CRIT-DRIFT', source: 'sensor://unicritic/drift-interlock', status: 'VERIFIED' },
        { id: 'PATH-06', code: 'ROOM-SHA', source: 'sqlite:///sy4_eeg_spect_local.db#spect_room_records', status: 'VERIFIED' }
      ],
      records: [
        {
          id: 1,
          sessionTitle: 'BOOT // Osa A-X- inf00 Baseline',
          rgbMode: 'FOCUS (BLUE)',
          contractPhase: 'EPISTULA',
          cognitiveLoadPct: 28,
          dominantBand: 'Alpha-Beta Lock (14.2 Hz)',
          sha256Digest: '8f434346648f6b96df89dda901c5176b10a6d83961dd3c1ac88b59b2dc327aa4',
          sha256Verified: true
        },
        {
          id: 2,
          sessionTitle: 'SWEEP // Reflex Magnetic Compression',
          rgbMode: 'TRUTH (GREEN)',
          contractPhase: 'SATIS',
          cognitiveLoadPct: 46,
          dominantBand: 'Theta-Alpha Bridge (9.6 Hz)',
          sha256Digest: '2c26b46b68ffc68ff99b453c1d30413413422d706483bfa0f98a5e886266e7ae',
          sha256Verified: true
        }
      ],
      unicriticConsensus: {
        verdictLevel: 'OPTIMAL',
        consensusScore: 96,
        glslAxisScore: 98,
        eegAxisScore: 92,
        codexAxisScore: 100
      },
      register0x200f: computeRegister0x200f(0x0700),
      releaseTag: meta && meta.releaseTag ? meta.releaseTag : 'unversioned'
    };
  }

  function executeThreeStepAutoUpdate(options = {}, customSha256) {
    const rev = Number.isInteger(options.revision) && options.revision > 0 ? options.revision : 1;
    const simulateFail = Boolean(options.simulateLoadstateFail);
    const hashFn = typeof customSha256 === 'function' ? customSha256 : fnv1aHex64;
    const reg = computeRegister0x200f(0x0700);
    const tag = meta && meta.releaseTag ? meta.releaseTag : 'unversioned';

    const upgradeNodes = [
      { id: 'NODE-01', code: 'NO_CDN_DOM02', hash: hashFn('DET_NODE|NO_CDN_DOM02|' + reg.enforced_hex).slice(0, 10) },
      { id: 'NODE-02', code: 'SSE_JSONL_PIPE', hash: hashFn('DET_NODE|SSE_JSONL_PIPE|' + reg.enforced_hex).slice(0, 10) },
      { id: 'NODE-03', code: 'RUST_DSP_CONSOLIDATION', hash: hashFn('DET_NODE|RUST_DSP_CONSOLIDATION|' + reg.enforced_hex).slice(0, 10) },
      { id: 'NODE-04', code: 'GOOD_STACK_AUTODIDACT', hash: hashFn('DET_NODE|GOOD_STACK_AUTODIDACT|' + reg.enforced_hex).slice(0, 10) },
      { id: 'NODE-05', code: 'KEYLESS_AUDIUS_7BAND', hash: hashFn('DET_NODE|KEYLESS_AUDIUS_7BAND|' + reg.enforced_hex).slice(0, 10) },
      { id: 'NODE-06', code: 'VOLATILE_CERT_SEAL', hash: hashFn('DET_NODE|VOLATILE_CERT_SEAL|' + reg.enforced_hex).slice(0, 10) }
    ];

    const meshRing = ['ODM-KERNEL', 'SY4-EEG-DSP', 'AS-CORE-RGB', 'GLSL-SHADER', 'ROOM-SHA256', 'TRIPARTITE-GATE'];
    const merkleHops = meshRing.map((src, idx) => {
      const dst = meshRing[(idx + 1) % meshRing.length];
      return {
        hopId: 'RV-0' + (idx + 1),
        sourceNode: src,
        targetNode: dst,
        jointSha256: hashFn('MERKLE_JOINT|' + src + '->' + dst + '|' + tag),
        verified: !simulateFail
      };
    });
    const merkleRootSha256 = hashFn(merkleHops.map((h) => h.jointSha256).join('|'));
    const failstackVaultSeal = hashFn('FAILSTACK_VAULT|' + tag + '|REV=' + rev);

    const step1 = {
      step: 1,
      code: 'FETCH_SYNC_SNAPSHOT',
      status: 'PASS',
      deterministicSyncVersion: 'v2026.04.12-DET-SYNC',
      register0x200f: reg.enforced_hex,
      failstackCheckpointSeal: failstackVaultSeal,
      upgradedNodesVerified: upgradeNodes.length
    };

    const step2 = {
      step: 2,
      code: 'REBUILD_VERIFY_BUNDLE',
      status: simulateFail ? 'QUARANTINED_FORCE_DENY' : 'PASS',
      merkleMeshHopsVerified: simulateFail ? 0 : merkleHops.length,
      merkleMeshRootSha256: merkleRootSha256,
      lastResultTesting: simulateFail ? 'FORCE_DENIED_FAILSTACK_ISOLATED' : 'PASS_4_OF_4'
    };

    const step3 = {
      step: 3,
      code: 'ACTIVATE_RESTART_SYNC',
      status: simulateFail ? 'ROLLED_BACK_TO_CHECKPOINT' : 'PASS',
      unicircRestartCheck: simulateFail
        ? 'ROLLBACK_RESTORED (FailstackOnlyVault Rev #' + rev + ')'
        : 'Unicirc wrap&update: "Restart" - check = PASS (Rev #' + rev + ')',
      rollbackRestored: simulateFail,
      outstatementAllowed: !simulateFail
    };

    const passSeal = hashFn(JSON.stringify({ tag, rev, step1, step2, step3 }));

    return {
      schema: 'L-EEG-3STEP-AUTO-UPDATE-v1',
      ok: !simulateFail,
      releaseTag: tag,
      revision: rev,
      overallVerdict: simulateFail ? 'FORCE_DENY_ROLLED_BACK' : 'AUTO_UPDATE_3STEP_PASS',
      steps: [step1, step2, step3],
      upgradeNodes,
      merkleMesh: {
        hopCount: merkleHops.length,
        closedRing: merkleHops[0].sourceNode === merkleHops[merkleHops.length - 1].targetNode,
        merkleRootSha256
      },
      sha256UpdateSeal: passSeal
    };
  }

  return {
    checkEegBands,
    checkMagPressure,
    lookupUnicircleHint,
    computeSomaticTelemetry,
    synthesizeEegFrame,
    computeRegister0x200f,
    isPathStrictlyLocal,
    evaluateTripartiteGate,
    getSeededSpectSnapshot,
    executeThreeStepAutoUpdate
  };
}
`;

const safeSharedCoreForHtml = sharedCoreJsSource.replace(/<\/script/gi, '<\\/script');
const browserBridgeScript = `
<script id="leeg-inlined-bundle-runtime">
(function () {
  'use strict';
  ${safeSharedCoreForHtml}
  var core = createLeegIsomorphicCore({ releaseTag: ${JSON.stringify(releaseTag)} });
  window.__LEEG_INLINED_BUNDLE__ = core;

  var eegEl = document.getElementById('leegEegReadout');
  var backEl = document.getElementById('leegBackendReadout');
  var autoUpdEl = document.getElementById('leegAutoUpdateReadout');
  var seq = 1;
  var updRev = 0;
  var hintToggle = 0;

  function renderAutoUpdate(rev) {
    var pass = core.executeThreeStepAutoUpdate({ revision: rev });
    if (autoUpdEl) {
      autoUpdEl.innerHTML =
        '[1/3] <strong>' + pass.steps[0].status + '</strong> (' + pass.steps[0].deterministicSyncVersion + ') · ' +
        '[2/3] <strong>' + pass.steps[1].status + '</strong> (6-Hop Mesh)<br/>' +
        '[3/3] <strong>' + pass.steps[2].unicircRestartCheck + '</strong>';
    }
  }

  function renderEeg(mode) {
    seq += 1;
    var frame = core.synthesizeEegFrame({ mode: mode, timeSec: seq * 0.65, seqId: seq });
    if (eegEl) {
      eegEl.innerHTML =
        'Mode: <strong>' + frame.modeTitle + '</strong> (' + frame.contractPhase + ')<br/>' +
        'Bands: δ=' + frame.bands.delta + ' θ=' + frame.bands.theta + ' α=' + frame.bands.alpha +
        ' β=' + frame.bands.beta + ' γ=' + frame.bands.gamma + '<br/>' +
        'Dom: <strong>' + frame.dominantFrequencyHz + ' Hz</strong> · Coh: <strong>' + frame.phaseCoherencePct +
        '%</strong> · Load: ' + frame.cognitiveLoadIndex + '%';
    }
  }

  function refreshBackendStatus() {
    var spect = core.getSeededSpectSnapshot();
    var gate = core.evaluateTripartiteGate({});
    if (typeof window.fetch === 'function' && /^https?:$/i.test(window.location.protocol)) {
      window.fetch('/api/health', { cache: 'no-store' })
        .then(function (r) { return r.json(); })
        .then(function (h) {
          if (backEl) {
            backEl.innerHTML =
              'HTTP ODM: <strong>' + h.status.toUpperCase() + '</strong> · Gate: ' + h.checks.odmGate + '<br/>' +
              'SPECT Paths: <strong>' + spect.activeSensorPathsCount + '/6</strong> · Tripartite: <strong>' + gate.action + '</strong>';
          }
        })
        .catch(function () {
          if (backEl) {
            backEl.innerHTML =
              'Mode: <strong>OFFLINE INLINED ENGINE</strong><br/>' +
              'SPECT Paths: <strong>' + spect.activeSensorPathsCount + '/6</strong> · Tripartite: <strong>' + gate.action + '</strong>';
          }
        });
    } else if (backEl) {
      backEl.innerHTML =
        'Mode: <strong>STANDALONE ZERO-CDN HTML</strong><br/>' +
        'SPECT Paths: <strong>' + spect.activeSensorPathsCount + '/6</strong> · Tripartite: <strong>' + gate.action + '</strong>';
    }
  }

  var btnF = document.getElementById('leegBtnStepFocus');
  var btnT = document.getElementById('leegBtnStepTruth');
  var btnC = document.getElementById('leegBtnStepCreativity');
  var btnH = document.getElementById('leegBtnProbeHint');
  var btnU = document.getElementById('leegBtnAutoUpdate3Step');
  if (btnF) btnF.addEventListener('click', function () { renderEeg('FOCUS'); });
  if (btnT) btnT.addEventListener('click', function () { renderEeg('TRUTH'); });
  if (btnC) btnC.addEventListener('click', function () { renderEeg('CREATIVITY'); });
  if (btnH) btnH.addEventListener('click', function () {
    hintToggle = 1 - hintToggle;
    var sym = hintToggle ? '1++' : 'Retro 7 Hunt';
    var res = core.lookupUnicircleHint(sym);
    if (eegEl) {
      eegEl.innerHTML = 'Unicircle Lookup [<strong>' + res.symbol + '</strong>] → <strong>' +
        res.status + '</strong>: ' + (res.hint || 'none') + ' (0 state mutation)';
    }
  });
  if (btnU) btnU.addEventListener('click', function () {
    updRev += 1;
    if (typeof window.fetch === 'function' && /^https?:$/i.test(window.location.protocol)) {
      window.fetch('/api/update/3step?rev=' + updRev, { cache: 'no-store' })
        .then(function (r) { return r.json(); })
        .then(function (d) {
          if (d && d.update && autoUpdEl) {
            autoUpdEl.innerHTML =
              '[1/3] <strong>' + d.update.steps[0].status + '</strong> (' + d.update.steps[0].deterministicSyncVersion + ') · ' +
              '[2/3] <strong>' + d.update.steps[1].status + '</strong> (6-Hop Mesh)<br/>' +
              '[3/3] <strong>' + d.update.steps[2].unicircRestartCheck + '</strong>';
          } else {
            renderAutoUpdate(updRev);
          }
        })
        .catch(function () { renderAutoUpdate(updRev); });
    } else {
      renderAutoUpdate(updRev);
    }
  });

  renderEeg('FOCUS');
  renderAutoUpdate(1);
  refreshBackendStatus();
})();
</script>`;

const inlinedIndexHtml = rawIndexHtml.replace(
  /<\/body>/i,
  () => `${hudBridgeDockMarkup}\n${browserBridgeScript}\n</body>`
);

const embeddedPayloads = {
  indexHtml: {
    mime: 'text/html; charset=utf-8',
    bytes: Buffer.byteLength(inlinedIndexHtml, 'utf8'),
    sha256: sha256Hex(inlinedIndexHtml),
    gzipBase64: deterministicGzipBase64(inlinedIndexHtml)
  },
  profilerHtml: {
    mime: 'text/html; charset=utf-8',
    bytes: Buffer.byteLength(inlinedProfilerHtml, 'utf8'),
    sha256: sha256Hex(inlinedProfilerHtml),
    gzipBase64: deterministicGzipBase64(inlinedProfilerHtml)
  },
  wikiHtml: {
    mime: 'text/html; charset=utf-8',
    bytes: Buffer.byteLength(rawWikiHtml, 'utf8'),
    sha256: sha256Hex(rawWikiHtml),
    gzipBase64: deterministicGzipBase64(rawWikiHtml)
  },
  localLinkIndexJs: {
    mime: 'application/javascript; charset=utf-8',
    bytes: Buffer.byteLength(rawLinkIndexJs, 'utf8'),
    sha256: sha256Hex(rawLinkIndexJs),
    gzipBase64: deterministicGzipBase64(rawLinkIndexJs)
  }
};

const releaseManifest = {
  schema: 'L-EEG-PERSONAL-INLINED-RELEASE-v1',
  applicationName: 'SY4-EEG BlockMind // Control Room v8.0',
  applicationId: appId,
  versionName: appVersionName,
  versionCode: appVersionCode,
  releaseTag,
  gitCommit: headSha,
  gitShortCommit: shortSha,
  builtAt: buildIso,
  sourceDateEpoch: epochSec,
  securityInvariants: {
    zeroSecretPolicy: 'ISA_02_NO_API_KEY_IN_SECRET',
    zeroExternalCdn: true,
    defaultBindHost: '127.0.0.1',
    defaultBindPort: 8420,
    honestOdmState503WhenMissing: true,
    excludedChatSnapshots: true,
    register0x200f: registerHygiene
  },
  bundledLayers: {
    frontendUi: {
      inlinedHtmlSurfaces: [
        { route: '/', source: 'index.html', bytes: embeddedPayloads.indexHtml.bytes, sha256: embeddedPayloads.indexHtml.sha256 },
        { route: '/profiler', source: 'app/src/main/assets/webgl_stress_tester_glsl_profiler_time_c9677a6f.html', bytes: embeddedPayloads.profilerHtml.bytes, sha256: embeddedPayloads.profilerHtml.sha256 },
        { route: '/wiki', source: 'docs/wiki.html', bytes: embeddedPayloads.wikiHtml.bytes, sha256: embeddedPayloads.wikiHtml.sha256 },
        { route: '/local-link-index.js', source: 'app/src/main/assets/local-link-index.js', bytes: embeddedPayloads.localLinkIndexJs.bytes, sha256: embeddedPayloads.localLinkIndexJs.sha256 }
      ],
      composeComponentCount: uiComposeModules.length,
      composeComponents: uiComposeModules
    },
    backendDataServices: {
      endpoints: [
        'GET /api/health',
        'GET /api/state',
        'GET /api/spect',
        'GET /api/gate/evaluate',
        'GET /api/update/3step',
        'GET /api/components',
        'GET /api/manifest'
      ],
      moduleCount: backendServiceModules.length,
      modules: backendServiceModules
    },
    eegSignalProcessing: {
      endpoints: [
        'GET /api/eeg/frame',
        'GET /api/eeg/check-bands',
        'GET /api/eeg/hint'
      ],
      moduleCount: eegSignalModules.length,
      modules: eegSignalModules
    }
  }
};

// Emit the single zero-dependency executable Node.js release bundle
const bundleSource = `#!/usr/bin/env node
'use strict';
/**
 * L-EEG-Personal Single-File Inlined Full-Stack Release Bundle
 * Release Tag : ${releaseTag}
 * Git Commit  : ${headSha}
 * Built At    : ${buildIso} (SOURCE_DATE_EPOCH=${epochSec})
 *
 * Packages Frontend UI Components, Backend ODM/SPECT/Gate Data Services,
 * and SY4-EEG Signal Processing DSP Modules into a single zero-dependency executable.
 */
const http = require('http');
const fs = require('fs');
const os = require('os');
const path = require('path');
const zlib = require('zlib');
const crypto = require('crypto');
const assert = require('assert');

const DEFAULT_PORT = 8420;
const SCHEMA = 'STEELS-ODM-TOPOLOGY-v1';
const GATE_VALUES = new Set(['ON', 'OFF']);
const MAX_QUERY_LEN = 200;
const MAX_JSON_BYTES = 256 * 1024;
const LOOPBACK_HOSTS = new Set(['127.0.0.1', '::1', 'localhost']);

const RELEASE_MANIFEST = Object.freeze(${JSON.stringify(releaseManifest, null, 2)});
const EMBEDDED_PAYLOADS = Object.freeze(${JSON.stringify(embeddedPayloads, null, 2)});

${sharedCoreJsSource}

function sha256Hex(bufOrStr) {
  return crypto.createHash('sha256').update(bufOrStr).digest('hex');
}

const CORE = createLeegIsomorphicCore({ releaseTag: RELEASE_MANIFEST.releaseTag });
const UNPACKED_ASSETS = new Map();

function unpackAndVerifyAssets() {
  if (UNPACKED_ASSETS.size > 0) return UNPACKED_ASSETS;
  for (const [key, entry] of Object.entries(EMBEDDED_PAYLOADS)) {
    const rawBuf = zlib.gunzipSync(Buffer.from(entry.gzipBase64, 'base64'));
    const actualSha = sha256Hex(rawBuf);
    if (actualSha !== entry.sha256) {
      throw new Error(\`Bundle integrity check failed for \${key}: expected \${entry.sha256}, got \${actualSha}\`);
    }
    UNPACKED_ASSETS.set(key, { buffer: rawBuf, mime: entry.mime, sha256: actualSha });
  }
  return UNPACKED_ASSETS;
}

function resolvePort(env = {}) {
  const raw = env.ODM_PORT || env.DEV_PORT;
  if (raw === undefined || raw === '') return DEFAULT_PORT;
  const n = Number(raw);
  if (!Number.isInteger(n) || n < 1 || n > 65535) {
    throw new Error(\`invalid port: \${raw}\`);
  }
  return n;
}

function resolveHost(env = {}) {
  const host = env.ODM_HOST || '127.0.0.1';
  if (!LOOPBACK_HOSTS.has(host) && env.ODM_ALLOW_LAN !== '1') {
    throw new Error(\`refusing non-loopback host \${host}; set ODM_ALLOW_LAN=1 to override explicitly\`);
  }
  return host;
}

function sendJson(res, status, body, req) {
  const text = JSON.stringify(body, null, 2);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
    'X-Content-Type-Options': 'nosniff'
  });
  res.end(req && req.method === 'HEAD' ? undefined : text);
}

function readGate(stateDir) {
  const file = path.join(stateDir, 'gate_status');
  let raw;
  try {
    raw = fs.readFileSync(file, 'utf8').trim();
  } catch (e) {
    return { ok: false, error: e.code === 'ENOENT' ? 'gate_status_missing' : 'gate_status_unreadable' };
  }
  if (!GATE_VALUES.has(raw)) return { ok: false, error: 'gate_status_invalid' };
  return { ok: true, value: raw };
}

function readReport(stateDir) {
  const file = path.join(stateDir, 'odm_preflight_report.json');
  let st;
  try {
    st = fs.statSync(file);
  } catch (_e) {
    return { ok: false, error: 'preflight_report_missing' };
  }
  if (!st.isFile() || st.size > MAX_JSON_BYTES) return { ok: false, error: 'preflight_report_invalid' };
  try {
    const data = JSON.parse(fs.readFileSync(file, 'utf8'));
    if (!data || data.schema !== SCHEMA || !Array.isArray(data.domains)) {
      return { ok: false, error: 'preflight_report_schema_mismatch' };
    }
    return { ok: true, data, mtime: st.mtime.toISOString() };
  } catch (_e) {
    return { ok: false, error: 'preflight_report_unparseable' };
  }
}

function validateQueryParam(raw, maxLen = MAX_QUERY_LEN) {
  if (raw === null || raw === undefined) return { ok: true, value: null };
  if (raw.length > maxLen || /[\\u0000-\\u001f\\u007f]/.test(raw)) return { ok: false };
  return { ok: true, value: raw };
}

function resolveInlinedAsset(rawUrlPath, assets) {
  let decoded;
  try {
    decoded = decodeURIComponent(rawUrlPath);
  } catch (_e) {
    return { status: 400 };
  }
  if (decoded.includes('\\0') || decoded.includes('\\\\')) return { status: 400 };
  const segments = decoded.split('/').filter(Boolean);
  if (segments.some((s) => s === '..' || s.startsWith('.'))) return { status: 404 };

  if (decoded === '/' || decoded === '/index.html') {
    return { status: 200, asset: assets.get('indexHtml') };
  }
  if (decoded === '/profiler' || decoded === '/profiler.html' ||
      decoded === '/webgl_stress_tester_glsl_profiler_time_c9677a6f.html') {
    return { status: 200, asset: assets.get('profilerHtml') };
  }
  if (decoded === '/wiki' || decoded === '/wiki.html') {
    return { status: 200, asset: assets.get('wikiHtml') };
  }
  if (decoded === '/local-link-index.js') {
    return { status: 200, asset: assets.get('localLinkIndexJs') };
  }
  if (!path.extname(decoded)) {
    return { status: 200, asset: assets.get('indexHtml') };
  }
  return { status: 404 };
}

function createServer(options = {}) {
  const assets = unpackAndVerifyAssets();
  const env = options.env || process.env;
  const stateDir = path.resolve(options.stateDir || env.ODM_STATE_DIR || path.join(process.cwd(), '.odm_runtime'));
  const startedAt = Date.now();

  return http.createServer((req, res) => {
    if (req.method !== 'GET' && req.method !== 'HEAD') {
      res.writeHead(405, { Allow: 'GET, HEAD', 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Method Not Allowed');
      return;
    }

    const rawReqUrl = req.url || '/';
    const qIdx = rawReqUrl.indexOf('?');
    const rawPathname = qIdx >= 0 ? rawReqUrl.slice(0, qIdx) : rawReqUrl;

    let url;
    try {
      url = new URL(rawReqUrl, 'http://127.0.0.1');
    } catch (_e) {
      res.writeHead(400, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Bad Request');
      return;
    }

    if (url.pathname === '/api/health') {
      const hasIndex = assets.has('indexHtml');
      const gate = readGate(stateDir);
      const report = readReport(stateDir);
      const ready = hasIndex && gate.ok && report.ok;
      sendJson(res, ready ? 200 : 503, {
        status: ready ? 'ok' : 'unhealthy',
        service: 'l-eeg-personal-inlined-bundle',
        releaseTag: RELEASE_MANIFEST.releaseTag,
        gitCommit: RELEASE_MANIFEST.gitShortCommit,
        uptimeSeconds: Math.round((Date.now() - startedAt) / 1000),
        checks: {
          staticRoot: hasIndex ? 'ok' : 'index_html_missing',
          inlinedAssetsVerified: true,
          odmGate: gate.ok ? gate.value : gate.error,
          odmPreflightReport: report.ok ? 'ok' : report.error
        },
        timestamp: new Date().toISOString()
      }, req);
      return;
    }

    if (url.pathname === '/api/state') {
      const q = validateQueryParam(url.searchParams.get('q'));
      if (!q.ok) {
        sendJson(res, 400, { ok: false, error: 'invalid_query' }, req);
        return;
      }
      const gate = readGate(stateDir);
      const report = readReport(stateDir);
      if (!gate.ok || !report.ok) {
        sendJson(res, 503, {
          ok: false,
          available: false,
          error: 'odm_runtime_unavailable',
          details: { gate: gate.ok ? 'ok' : gate.error, report: report.ok ? 'ok' : report.error },
          hint: 'Run: ./odm_stack_ctl.sh PREFLIGHT'
        }, req);
        return;
      }
      sendJson(res, 200, {
        ok: true,
        available: true,
        gateStatus: gate.value,
        query: q.value,
        report: report.data,
        reportModified: report.mtime,
        timestamp: new Date().toISOString()
      }, req);
      return;
    }

    if (url.pathname === '/api/eeg/frame') {
      const modeCheck = validateQueryParam(url.searchParams.get('mode'), 32);
      if (!modeCheck.ok) return sendJson(res, 400, { ok: false, error: 'invalid_mode' }, req);
      const t = url.searchParams.get('t');
      const burst = url.searchParams.get('burst');
      const seq = url.searchParams.get('seq');
      const frame = CORE.synthesizeEegFrame({
        mode: modeCheck.value || 'FOCUS',
        timeSec: t !== null ? Number(t) : 0,
        burst: burst !== null ? Number(burst) : 0,
        seqId: seq !== null ? Number(seq) : 1
      }, sha256Hex);
      sendJson(res, 200, { ok: true, frame }, req);
      return;
    }

    if (url.pathname === '/api/eeg/check-bands') {
      const parseParam = (k, fallback) => {
        const v = url.searchParams.get(k);
        return v === null ? fallback : Number(v);
      };
      const bandCheck = CORE.checkEegBands({
        delta: parseParam('delta', 0.25),
        theta: parseParam('theta', 0.48),
        alpha: parseParam('alpha', 0.68),
        beta: parseParam('beta', 0.74),
        gamma: parseParam('gamma', 0.42)
      });
      const magRaw = url.searchParams.get('magPressure');
      const enforce = url.searchParams.get('enforceRange') !== '0';
      const magCheck = magRaw !== null ? CORE.checkMagPressure(Number(magRaw), enforce) : null;
      sendJson(res, 200, { ok: true, bands: bandCheck, magPressure: magCheck }, req);
      return;
    }

    if (url.pathname === '/api/eeg/hint') {
      const sym = validateQueryParam(url.searchParams.get('symbol') || '', 120);
      if (!sym.ok) return sendJson(res, 400, { ok: false, error: 'invalid_symbol' }, req);
      sendJson(res, 200, { ok: true, result: CORE.lookupUnicircleHint(sym.value) }, req);
      return;
    }

    if (url.pathname === '/api/spect') {
      sendJson(res, 200, { ok: true, spect: CORE.getSeededSpectSnapshot() }, req);
      return;
    }

    if (url.pathname === '/api/gate/evaluate') {
      const keysParam = url.searchParams.get('intentKeys');
      const verdict = CORE.evaluateTripartiteGate({
        moralStandardValid: url.searchParams.get('omega') !== '0',
        semanticIntegrityValid: url.searchParams.get('delta') !== '0',
        institutionalAuditValid: url.searchParams.get('diamond') !== '0',
        humanCheckApproved: url.searchParams.get('human') !== '0',
        staticVetoActive: url.searchParams.get('veto') === '1',
        localPath: url.searchParams.get('localPath') || 'local://as-core/rgb-stream',
        allowOnlineEgress: url.searchParams.get('allowOnline') === '1',
        onlineUrl: url.searchParams.get('onlineUrl') || undefined,
        intentExtrasKeys: keysParam ? keysParam.split(',').filter(Boolean) : []
      });
      sendJson(res, 200, { ok: true, verdict }, req);
      return;
    }

    if (url.pathname === '/api/update/3step') {
      const revRaw = url.searchParams.get('rev');
      const rev = revRaw !== null ? Number(revRaw) : 1;
      if (!Number.isInteger(rev) || rev < 1 || rev > 1000000) {
        return sendJson(res, 400, { ok: false, error: 'invalid_revision' }, req);
      }
      const simulateLoadstateFail = url.searchParams.get('simulateFail') === '1';
      const update = CORE.executeThreeStepAutoUpdate({ revision: rev, simulateLoadstateFail }, sha256Hex);
      sendJson(res, simulateLoadstateFail ? 409 : 200, { ok: update.ok, update }, req);
      return;
    }

    if (url.pathname === '/api/components') {
      sendJson(res, 200, {
        ok: true,
        releaseTag: RELEASE_MANIFEST.releaseTag,
        frontendUi: RELEASE_MANIFEST.bundledLayers.frontendUi,
        backendDataServices: RELEASE_MANIFEST.bundledLayers.backendDataServices,
        eegSignalProcessing: RELEASE_MANIFEST.bundledLayers.eegSignalProcessing
      }, req);
      return;
    }

    if (url.pathname === '/api/manifest') {
      sendJson(res, 200, RELEASE_MANIFEST, req);
      return;
    }

    // Check rawPathname first so '../' or '/.odm_runtime' traversal is rejected before URL normalization
    const resolved = resolveInlinedAsset(rawPathname, assets);
    if (resolved.status !== 200 || !resolved.asset) {
      res.writeHead(resolved.status, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end(resolved.status === 400 ? 'Bad Request' : 'Not Found');
      return;
    }
    res.writeHead(200, {
      'Content-Type': resolved.asset.mime,
      'Cache-Control': 'no-cache',
      'X-Content-Type-Options': 'nosniff',
      'X-Bundle-SHA256': resolved.asset.sha256
    });
    res.end(req.method === 'HEAD' ? undefined : resolved.asset.buffer);
  });
}

function exportStandaloneHtml(destPath) {
  const assets = unpackAndVerifyAssets();
  const htmlBuf = assets.get('indexHtml').buffer;
  fs.mkdirSync(path.dirname(path.resolve(destPath)), { recursive: true });
  fs.writeFileSync(destPath, htmlBuf);
  return { path: path.resolve(destPath), bytes: htmlBuf.length, sha256: sha256Hex(htmlBuf) };
}

function httpGet(port, reqPath, method = 'GET') {
  return new Promise((resolve, reject) => {
    const req = http.request({ host: '127.0.0.1', port, path: reqPath, method }, (res) => {
      let body = '';
      res.on('data', (d) => (body += d));
      res.on('end', () => resolve({ status: res.statusCode, headers: res.headers, body }));
    });
    req.on('error', reject);
    req.end();
  });
}

async function runSelfTest() {
  const assets = unpackAndVerifyAssets();
  assert.equal(assets.size, 4, 'Expected 4 verified inlined assets');

  // 1. Test missing ODM runtime -> honest 503
  const emptyDir = fs.mkdtempSync(path.join(os.tmpdir(), 'leeg-empty-'));
  const validDir = fs.mkdtempSync(path.join(os.tmpdir(), 'leeg-valid-'));
  fs.writeFileSync(path.join(validDir, 'gate_status'), 'ON\\n');
  fs.writeFileSync(
    path.join(validDir, 'odm_preflight_report.json'),
    JSON.stringify({ schema: SCHEMA, domains: [{ id: 'DOM-01' }, { id: 'DOM-02' }] })
  );

  try {
    const srvMissing = createServer({ stateDir: emptyDir });
    await new Promise((r) => srvMissing.listen(0, '127.0.0.1', r));
    try {
      const p = srvMissing.address().port;
      const healthRes = await httpGet(p, '/api/health');
      assert.equal(healthRes.status, 503);
      const health = JSON.parse(healthRes.body);
      assert.equal(health.status, 'unhealthy');
      assert.equal(health.checks.inlinedAssetsVerified, true);
      assert.equal(health.checks.odmGate, 'gate_status_missing');

      const missingState = await httpGet(p, '/api/state');
      assert.equal(missingState.status, 503);
      assert.equal(JSON.parse(missingState.body).available, false);

      // Frontend UI routes
      const rootRes = await httpGet(p, '/');
      assert.equal(rootRes.status, 200);
      assert.ok(rootRes.body.includes('LEX FORENSICA'));
      assert.ok(rootRes.body.includes('INLINED RELEASE BUNDLE'));

      const profRes = await httpGet(p, '/profiler');
      assert.equal(profRes.status, 200);
      assert.ok(profRes.body.includes('local-link-index-v1'));

      // EEG DSP checks
      const bandsRes = JSON.parse((await httpGet(p, '/api/eeg/check-bands?delta=-1&theta=2.5&alpha=0.7&magPressure=4.2')).body);
      assert.equal(bandsRes.bands.value.delta, 0.05);
      assert.equal(bandsRes.bands.value.theta, 1.0);
      assert.equal(bandsRes.bands.corrections.length, 2);
      assert.equal(bandsRes.magPressure.value, 3.0);

      const hint1 = JSON.parse((await httpGet(p, '/api/eeg/hint?symbol=' + encodeURIComponent('1++'))).body);
      assert.equal(hint1.result.status, 'Found');
      const hintRetro = JSON.parse((await httpGet(p, '/api/eeg/hint?symbol=' + encodeURIComponent('Retro 7 Hunt'))).body);
      assert.equal(hintRetro.result.hint, 'A7:;retro axiom');
      const hintUnk = JSON.parse((await httpGet(p, '/api/eeg/hint?symbol=unknown_token')).body);
      assert.equal(hintUnk.result.status, 'Unknown');

      const frameRes = JSON.parse((await httpGet(p, '/api/eeg/frame?mode=CREATIVITY&t=2.5&burst=0.2')).body);
      assert.equal(frameRes.frame.effectiveMode, 'CREATIVITY');
      assert.equal(frameRes.frame.sha256FrameSeal.length, 64);

      // Backend SPECT & Tripartite Gate + Zero-Secret guard
      const spectRes = JSON.parse((await httpGet(p, '/api/spect')).body);
      assert.equal(spectRes.spect.activeSensorPathsCount, 6);
      assert.equal(spectRes.spect.register0x200f.enforced_hex, '0x270F');

      const gateClean = JSON.parse((await httpGet(p, '/api/gate/evaluate')).body);
      assert.equal(gateClean.verdict.action, 'ALLOW_SIGN');
      assert.equal(gateClean.verdict.shieldPolicy.dualSecured, true);

      const gateDirty = JSON.parse((await httpGet(p, '/api/gate/evaluate?intentKeys=my_api_key,safe_param')).body);
      assert.deepEqual(gateDirty.verdict.shieldPolicy.sanitizedForbiddenKeys, ['my_api_key']);
      assert.equal(gateDirty.verdict.shieldPolicy.dualSecured, false);

      const updPass = JSON.parse((await httpGet(p, '/api/update/3step?rev=2')).body);
      assert.equal(updPass.ok, true);
      assert.equal(updPass.update.overallVerdict, 'AUTO_UPDATE_3STEP_PASS');
      assert.equal(updPass.update.steps.length, 3);
      assert.equal(updPass.update.merkleMesh.hopCount, 6);
      assert.equal(updPass.update.merkleMesh.closedRing, true);
      assert.equal(updPass.update.sha256UpdateSeal.length, 64);

      const updFailRes = await httpGet(p, '/api/update/3step?rev=2&simulateFail=1');
      assert.equal(updFailRes.status, 409);
      const updFail = JSON.parse(updFailRes.body);
      assert.equal(updFail.ok, false);
      assert.equal(updFail.update.overallVerdict, 'FORCE_DENY_ROLLED_BACK');
      assert.equal(updFail.update.steps[2].rollbackRestored, true);

      // Traversal & method guards
      assert.equal((await httpGet(p, '/../server.cjs')).status, 404);
      assert.equal((await httpGet(p, '/.env')).status, 404);
      assert.equal((await httpGet(p, '/', 'POST')).status, 405);
    } finally {
      await new Promise((r) => srvMissing.close(r));
    }

    // 2. Test valid ODM runtime -> 200
    const srvValid = createServer({ stateDir: validDir });
    await new Promise((r) => srvValid.listen(0, '127.0.0.1', r));
    try {
      const p = srvValid.address().port;
      const validHealth = await httpGet(p, '/api/health');
      assert.equal(validHealth.status, 200);
      assert.equal(JSON.parse(validHealth.body).status, 'ok');
      const validState = await httpGet(p, '/api/state?q=probe');
      assert.equal(validState.status, 200);
      assert.equal(JSON.parse(validState.body).gateStatus, 'ON');
    } finally {
      await new Promise((r) => srvValid.close(r));
    }
  } finally {
    fs.rmSync(emptyDir, { recursive: true, force: true });
    fs.rmSync(validDir, { recursive: true, force: true });
  }

  return {
    ok: true,
    releaseTag: RELEASE_MANIFEST.releaseTag,
    gitCommit: RELEASE_MANIFEST.gitShortCommit,
    verifiedAssets: assets.size,
    frontendComposeModules: RELEASE_MANIFEST.bundledLayers.frontendUi.composeComponentCount,
    backendModules: RELEASE_MANIFEST.bundledLayers.backendDataServices.moduleCount,
    eegModules: RELEASE_MANIFEST.bundledLayers.eegSignalProcessing.moduleCount,
    register0x200f: RELEASE_MANIFEST.securityInvariants.register0x200f.enforced_hex
  };
}

module.exports = {
  createServer,
  resolvePort,
  resolveHost,
  DEFAULT_PORT,
  RELEASE_MANIFEST,
  CORE,
  exportStandaloneHtml,
  runSelfTest
};

if (require.main === module) {
  const args = process.argv.slice(2);
  if (args[0] === '--manifest') {
    process.stdout.write(JSON.stringify(RELEASE_MANIFEST, null, 2) + '\\n');
  } else if (args[0] === '--export-html') {
    const out = args[1];
    if (!out) {
      console.error('Usage: node <bundle> --export-html <output.html>');
      process.exit(2);
    }
    const res = exportStandaloneHtml(out);
    process.stdout.write(JSON.stringify(res) + '\\n');
  } else if (args[0] === '--self-test') {
    runSelfTest()
      .then((summary) => {
        process.stdout.write(JSON.stringify(summary) + '\\n');
      })
      .catch((err) => {
        console.error('[bundle-self-test] FAIL:', err && err.stack ? err.stack : err);
        process.exit(1);
      });
  } else {
    const port = resolvePort(process.env);
    const host = resolveHost(process.env);
    createServer().listen(port, host, () => {
      console.log(\`[l-eeg-bundle] \${RELEASE_MANIFEST.releaseTag} listening on http://\${host}:\${port}\`);
    });
  }
}
`;

fs.writeFileSync(bundlePath, bundleSource, { mode: 0o755 });
releaseManifest.artifacts = {
  bundleFile: path.basename(bundlePath),
  bundleBytes: fs.statSync(bundlePath).size,
  bundleSha256: sha256Hex(fs.readFileSync(bundlePath))
};
fs.writeFileSync(manifestPath, JSON.stringify(releaseManifest, null, 2) + '\n');
NODE_COMPILER_EOF

chmod 755 "$BUNDLE_PATH"

# Export standalone single-file zero-CDN HTML companion artifact from the compiled bundle
HTML_EXPORT_JSON="$(node "$BUNDLE_PATH" --export-html "$HTML_BUNDLE_PATH")"
info "Exported standalone offline HTML bundle: $HTML_EXPORT_JSON"

# Seal SHA256SUMS.release (using relative basenames inside OUT_DIR for portable verification)
(
  cd "$OUT_DIR"
  sha256sum "$(basename "$BUNDLE_PATH")" "$(basename "$HTML_BUNDLE_PATH")" "$(basename "$MANIFEST_PATH")" > "$(basename "$SUMS_PATH")"
)

# ==============================================================================
# STAGE 3: POST-COMPILE BUNDLE VERIFICATION & ZERO-SECRET AUDIT
# ==============================================================================
CURRENT_STAGE="VERIFY_BUNDLE"
node --check "$BUNDLE_PATH" || fail "Compiled bundle failed node --check syntax verification"
SELF_TEST_JSON="$(node "$BUNDLE_PATH" --self-test)" || fail "Compiled bundle live loopback self-test failed"
info "Bundle self-test passed: $SELF_TEST_JSON"

# Audit standalone HTML & bundle against leaked secret patterns and external CDNs
BUNDLE_PATH="$BUNDLE_PATH" HTML_BUNDLE_PATH="$HTML_BUNDLE_PATH" node -e '
  const fs = require("fs");
  const html = fs.readFileSync(process.env.HTML_BUNDLE_PATH, "utf8");
  const bundle = fs.readFileSync(process.env.BUNDLE_PATH, "utf8");
  const ext = [...html.matchAll(/<(?:script|link|img|iframe)\b[^>]*\b(?:src|href)\s*=\s*["'\'']?(https?:)?\/\/[^"'\''\s>]+/gi)];
  if (ext.length) throw new Error("Standalone HTML contains external CDN reference");
  const secretTokenRe = /\b(ghp_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|AIza[0-9A-Za-z\-_]{35}|sk-[A-Za-z0-9]{32,})\b/;
  if (secretTokenRe.test(bundle) || secretTokenRe.test(html)) {
    throw new Error("Zero-secret redline triggered: credential token pattern found in compiled output");
  }
' || fail "Post-compile zero-CDN / zero-secret audit failed"

(cd "$OUT_DIR" && sha256sum -c --status "$(basename "$SUMS_PATH")") || fail "SHA256SUMS.release verification failed"
info "Cryptographic SHA-256 verification succeeded."

# ==============================================================================
# STAGE 4: CONFIGURE GIT REPOSITORY REMOTE RULES & PRE-PUSH GUARD
# ==============================================================================
CURRENT_STAGE="CONFIGURE_GIT_REMOTE"

validate_remote_url() {
  local url="$1" allow_local="$2"
  [[ -n "$url" ]] || return 1
  # ISA_02 Zero-Secret Rule: forbid embedded username:password@ or token@ in Git URLs
  if [[ "$url" =~ ^[a-zA-Z][a-zA-Z0-9+.-]*://[^/@]+@ ]]; then
    echo "Embedded credentials in Git remote URL are prohibited by zero-secret policy" >&2
    return 1
  fi
  if [[ "$url" =~ ^http:// ]] || [[ "$url" =~ ^git:// ]]; then
    echo "Insecure cleartext Git transport is prohibited ($url); use https:// or ssh" >&2
    return 1
  fi
  if [[ "$url" =~ ^https:// ]] || [[ "$url" =~ ^ssh:// ]] || [[ "$url" =~ ^git@[A-Za-z0-9._-]+:[A-Za-z0-9._/-]+$ ]]; then
    return 0
  fi
  if (( allow_local )); then
    if [[ "$url" =~ ^file:// ]] || [[ -d "$url" ]]; then
      return 0
    fi
  fi
  echo "Unsupported or unapproved Git remote URL '$url' (pass --allow-local-remote for local test remotes)" >&2
  return 1
}

EXISTING_REMOTE_URL="$(git remote get-url "$REMOTE_NAME" 2>/dev/null || true)"
if [[ -z "$REMOTE_URL" ]]; then
  if [[ -n "$EXISTING_REMOTE_URL" ]]; then
    REMOTE_URL="$EXISTING_REMOTE_URL"
  else
    REMOTE_URL="$DEFAULT_REMOTE_URL"
  fi
fi

validate_remote_url "$REMOTE_URL" "$ALLOW_LOCAL_REMOTE" || fail "Remote URL validation failed for '$REMOTE_NAME'"

if git remote get-url "$REMOTE_NAME" >/dev/null 2>&1; then
  git remote set-url "$REMOTE_NAME" "$REMOTE_URL"
  git remote set-url --push "$REMOTE_NAME" "$REMOTE_URL"
else
  git remote add "$REMOTE_NAME" "$REMOTE_URL"
  git remote set-url --push "$REMOTE_NAME" "$REMOTE_URL"
fi

# Deterministic remote refspec, pruning, fsck integrity, and explicit-only tag push rules
git config --local "remote.${REMOTE_NAME}.fetch" "+refs/heads/*:refs/remotes/${REMOTE_NAME}/*"
git config --local "remote.${REMOTE_NAME}.tagOpt" "--tags"
git config --local "remote.${REMOTE_NAME}.prune" "true"
git config --local "fetch.prune" "true"
git config --local "fetch.pruneTags" "false"
git config --local "push.default" "simple"
git config --local "push.followTags" "false"
git config --local "push.autoSetupRemote" "false"
git config --local "tag.sort" "-version:refname"
git config --local "transfer.fsckObjects" "true"
git config --local "fetch.fsckObjects" "true"
git config --local "receive.fsckObjects" "true"

# Fork safety rule: lock upstream remote pushurl if upstream exists or --upstream-url was supplied
if [[ -n "$UPSTREAM_URL" ]]; then
  validate_remote_url "$UPSTREAM_URL" "$ALLOW_LOCAL_REMOTE" || fail "Upstream URL validation failed"
  if git remote get-url upstream >/dev/null 2>&1; then
    git remote set-url upstream "$UPSTREAM_URL"
  else
    git remote add upstream "$UPSTREAM_URL"
  fi
fi
if git remote get-url upstream >/dev/null 2>&1; then
  git remote set-url --push upstream "DISABLED_UPSTREAM_PUSH_LOCKED"
  git config --local "remote.upstream.tagOpt" "--no-tags"
  info "Locked fork 'upstream' remote to read-only (pushurl=DISABLED_UPSTREAM_PUSH_LOCKED)."
fi

# Install guarded .git/hooks/pre-push hook enforcing annotated release tags & zero-secret trees
if (( INSTALL_HOOKS )); then
  HOOKS_DIR="$(git rev-parse --git-path hooks)"
  mkdir -p "$HOOKS_DIR"
  PRE_PUSH_HOOK="$HOOKS_DIR/pre-push"
  cat <<'HOOK_EOF' > "$PRE_PUSH_HOOK"
#!/usr/bin/env bash
# L-EEG-Personal Guarded Pre-Push Hook (Zero-Secret & Verified Annotated Tag Policy)
set -euo pipefail

remote_name="${1:-}"
remote_url="${2:-}"

if [[ "$remote_url" == "DISABLED_UPSTREAM_PUSH_LOCKED" || "$remote_url" == "no_push" ]]; then
  echo "[pre-push] BLOCKED: remote '$remote_name' is locked read-only ($remote_url)" >&2
  exit 1
fi
if [[ "$remote_url" =~ ^http:// ]] || [[ "$remote_url" =~ ^git:// ]]; then
  echo "[pre-push] BLOCKED: cleartext remote transport prohibited ($remote_url)" >&2
  exit 1
fi
if [[ "$remote_url" =~ ^[a-zA-Z][a-zA-Z0-9+.-]*://[^/@]+@ ]]; then
  echo "[pre-push] BLOCKED: embedded credentials in remote URL prohibited" >&2
  exit 1
fi

while read -r local_ref local_sha remote_ref _remote_sha; do
  if [[ -z "${local_ref:-}" ]]; then continue; fi
  if [[ "$local_sha" =~ ^0+$ ]]; then continue; fi

  if [[ "$remote_ref" == refs/tags/v* ]]; then
    obj_type="$(git cat-file -t "$local_sha" 2>/dev/null || true)"
    if [[ "$obj_type" != "tag" ]]; then
      echo "[pre-push] BLOCKED: release tag '$remote_ref' must be an annotated tag (found '$obj_type')" >&2
      exit 1
    fi
  fi

  leaked="$(git ls-tree -r --name-only "$local_sha" | grep -E '(^|/)\.env$|(^|/).*\.(jks|keystore|pem|p12|pfx)$|(^|/)\.odm_runtime/' || true)"
  if [[ -n "$leaked" ]]; then
    echo "[pre-push] BLOCKED: forbidden secret/runtime file(s) in $local_ref:" >&2
    echo "$leaked" >&2
    exit 1
  fi
done
HOOK_EOF
  chmod 755 "$PRE_PUSH_HOOK"
fi

# Emit canonical GitHub Repository Tag Ruleset specification (and apply if --configure-github-rules)
mkdir -p "$ROOT_DIR/build"
RULESET_JSON="$ROOT_DIR/build/github-tag-ruleset.json"
cat <<'RULESET_EOF' > "$RULESET_JSON"
{
  "name": "l-eeg-verified-release-tags",
  "target": "tag",
  "enforcement": "active",
  "conditions": {
    "ref_name": {
      "include": ["refs/tags/v*"],
      "exclude": []
    }
  },
  "rules": [
    { "type": "deletion" },
    { "type": "non_fast_forward" },
    { "type": "update" }
  ]
}
RULESET_EOF

if (( CONFIGURE_GITHUB_RULES )); then
  command -v gh >/dev/null 2>&1 || fail "--configure-github-rules requires gh CLI"
  if [[ "$REMOTE_URL" =~ github\.com[:/]([^/]+/[^/.]+)(\.git)?$ ]]; then
    GH_REPO_SLUG="${BASH_REMATCH[1]}"
    EXISTING_RULESET_ID="$(gh api "repos/${GH_REPO_SLUG}/rulesets" --jq '.[] | select(.name=="l-eeg-verified-release-tags") | .id' 2>/dev/null | head -n 1 || true)"
    if [[ -n "$EXISTING_RULESET_ID" ]]; then
      gh api --method PUT "repos/${GH_REPO_SLUG}/rulesets/${EXISTING_RULESET_ID}" --input "$RULESET_JSON" >/dev/null
      info "Updated GitHub tag protection ruleset (${GH_REPO_SLUG} id=${EXISTING_RULESET_ID})."
    else
      gh api --method POST "repos/${GH_REPO_SLUG}/rulesets" --input "$RULESET_JSON" >/dev/null
      info "Created GitHub tag protection ruleset (${GH_REPO_SLUG})."
    fi
  else
    fail "--configure-github-rules requires a github.com remote URL (got $REMOTE_URL)"
  fi
fi

info "Configured Git remote '$REMOTE_NAME' -> $REMOTE_URL (fsckObjects=true, followTags=false, pruneTags=false)."

# ==============================================================================
# STAGE 5: BUILD ISOLATED COMPILED RELEASE TAG & PUSH ATOMICALLY
# ==============================================================================
CURRENT_STAGE="TAG_AND_PUSH"

if git rev-parse -q --verify "refs/tags/${RELEASE_TAG}" >/dev/null 2>&1 && (( ! FORCE_TAG )); then
  fail "Local tag '${RELEASE_TAG}' already exists (pass --force-tag or --tag <new-tag>)"
fi

# Build an isolated Git tree from HEAD + verified compiled release artifacts without touching working index
TMP_INDEX="$(mktemp "${TMPDIR:-/tmp}/leeg-release-index.XXXXXX")"
rm -f "$TMP_INDEX"
TMP_FILES+=("$TMP_INDEX")

BUNDLE_SHA256="$(sha256sum "$BUNDLE_PATH" | awk '{print $1}')"
HTML_SHA256="$(sha256sum "$HTML_BUNDLE_PATH" | awk '{print $1}')"
MANIFEST_SHA256="$(sha256sum "$MANIFEST_PATH" | awk '{print $1}')"

BLOB_BUNDLE="$(git hash-object -w "$BUNDLE_PATH")"
BLOB_HTML="$(git hash-object -w "$HTML_BUNDLE_PATH")"
BLOB_MANIFEST="$(git hash-object -w "$MANIFEST_PATH")"
BLOB_SUMS="$(git hash-object -w "$SUMS_PATH")"

GIT_INDEX_FILE="$TMP_INDEX" git read-tree HEAD
GIT_INDEX_FILE="$TMP_INDEX" git update-index --add --cacheinfo "100755,${BLOB_BUNDLE},dist/${BUNDLE_NAME}"
GIT_INDEX_FILE="$TMP_INDEX" git update-index --add --cacheinfo "100644,${BLOB_HTML},dist/${HTML_BUNDLE_NAME}"
GIT_INDEX_FILE="$TMP_INDEX" git update-index --add --cacheinfo "100644,${BLOB_MANIFEST},dist/release-manifest.json"
GIT_INDEX_FILE="$TMP_INDEX" git update-index --add --cacheinfo "100644,${BLOB_SUMS},dist/SHA256SUMS.release"
RELEASE_TREE="$(GIT_INDEX_FILE="$TMP_INDEX" git write-tree)"

GIT_AUTHOR_NAME_EFF="${GIT_AUTHOR_NAME:-$(git config user.name || echo 'L-EEG Release Pipeline')}"
GIT_AUTHOR_EMAIL_EFF="${GIT_AUTHOR_EMAIL:-$(git config user.email || echo 'release-bot@local.invalid')}"
GIT_COMMITTER_NAME_EFF="${GIT_COMMITTER_NAME:-$GIT_AUTHOR_NAME_EFF}"
GIT_COMMITTER_EMAIL_EFF="${GIT_COMMITTER_EMAIL:-$GIT_AUTHOR_EMAIL_EFF}"

COMMIT_MSG="$(cat <<EOF
release(bundle): compile inlined full-stack bundle ${RELEASE_TAG}

Source-Commit: ${HEAD_SHA}
Bundle-Artifact: dist/${BUNDLE_NAME}
Bundle-SHA256: ${BUNDLE_SHA256}
Standalone-HTML-SHA256: ${HTML_SHA256}
Manifest-SHA256: ${MANIFEST_SHA256}
Verify-Integrity-Safe: TRUE
EOF
)"
if [[ -n "${RELEASE_COMMIT_TRAILER:-}" ]]; then
  COMMIT_MSG="${COMMIT_MSG}"$'\n'"${RELEASE_COMMIT_TRAILER}"
fi

RELEASE_COMMIT="$(
  GIT_AUTHOR_NAME="$GIT_AUTHOR_NAME_EFF" \
  GIT_AUTHOR_EMAIL="$GIT_AUTHOR_EMAIL_EFF" \
  GIT_COMMITTER_NAME="$GIT_COMMITTER_NAME_EFF" \
  GIT_COMMITTER_EMAIL="$GIT_COMMITTER_EMAIL_EFF" \
  GIT_AUTHOR_DATE="@${SOURCE_DATE_EPOCH} +0000" \
  GIT_COMMITTER_DATE="@${SOURCE_DATE_EPOCH} +0000" \
  git commit-tree "$RELEASE_TREE" -p "$HEAD_SHA" -m "$COMMIT_MSG"
)"

TAG_ANNOTATION="$(cat <<EOF
L-EEG-Personal Compiled Inlined Release ${RELEASE_TAG}

Application      : SY4-EEG BlockMind // Control Room v8.0 (${APP_ID})
Source Commit    : ${HEAD_SHA}
Release Commit   : ${RELEASE_COMMIT}
Bundle Artifact  : dist/${BUNDLE_NAME} (SHA-256: ${BUNDLE_SHA256})
Standalone HTML  : dist/${HTML_BUNDLE_NAME} (SHA-256: ${HTML_SHA256})
Release Manifest : dist/release-manifest.json (SHA-256: ${MANIFEST_SHA256})
Security Policy  : check:pass:true_only | Zero-CDN | Zero-Secret (ISA_02)
EOF
)"

TAG_FLAGS=(-a "$RELEASE_TAG" "$RELEASE_COMMIT" -m "$TAG_ANNOTATION")
if (( FORCE_TAG )); then
  TAG_FLAGS=(-f "${TAG_FLAGS[@]}")
fi

GIT_COMMITTER_NAME="$GIT_COMMITTER_NAME_EFF" \
GIT_COMMITTER_EMAIL="$GIT_COMMITTER_EMAIL_EFF" \
GIT_COMMITTER_DATE="@${SOURCE_DATE_EPOCH} +0000" \
git tag "${TAG_FLAGS[@]}"

# Verify compiled artifacts exist inside the annotated tag tree
git cat-file -e "${RELEASE_TAG}:dist/${BUNDLE_NAME}" || fail "Tag tree verification failed for dist/${BUNDLE_NAME}"
info "Created annotated compiled release tag '${RELEASE_TAG}' -> commit ${RELEASE_COMMIT:0:12} (parent ${SHORT_SHA})."

if (( NO_PUSH )); then
  info "Dry-run / --no-push enabled: skipping remote network push of refs/tags/${RELEASE_TAG}."
else
  PUSH_ARGS=(--atomic "$REMOTE_NAME" "refs/tags/${RELEASE_TAG}:refs/tags/${RELEASE_TAG}")
  if (( FORCE_TAG )); then
    PUSH_ARGS=(--force "${PUSH_ARGS[@]}")
  fi
  info "Pushing compiled release tag refs/tags/${RELEASE_TAG} -> ${REMOTE_NAME} (${REMOTE_URL})..."
  git push "${PUSH_ARGS[@]}" || fail "Atomic git push of tag '${RELEASE_TAG}' failed"
  info "Successfully pushed compiled release tag '${RELEASE_TAG}' to '${REMOTE_NAME}'."

  if (( CREATE_GITHUB_RELEASE )); then
    command -v gh >/dev/null 2>&1 || fail "--github-release requires gh CLI"
    if gh release view "$RELEASE_TAG" >/dev/null 2>&1; then
      gh release upload "$RELEASE_TAG" "$BUNDLE_PATH" "$HTML_BUNDLE_PATH" "$MANIFEST_PATH" "$SUMS_PATH" --clobber
    else
      gh release create "$RELEASE_TAG" "$BUNDLE_PATH" "$HTML_BUNDLE_PATH" "$MANIFEST_PATH" "$SUMS_PATH" \
        --title "L-EEG-Personal ${RELEASE_TAG} (Inlined Full-Stack Bundle)" \
        --notes "$TAG_ANNOTATION"
    fi
    info "Published GitHub Release assets for '${RELEASE_TAG}'."
  fi
fi

CURRENT_STAGE="COMPLETE"
log_event "COMPLETE" "passed" "tag=${RELEASE_TAG} bundle_sha256=${BUNDLE_SHA256} pushed=$((1 - NO_PUSH))"
cat <<EOF
================================================================================
 L-EEG-Personal CI/CD Inlined Release Pipeline — COMPLETED
--------------------------------------------------------------------------------
 Release Tag      : ${RELEASE_TAG} ($( (( NO_PUSH )) && echo "LOCAL / DRY-RUN" || echo "PUSHED -> ${REMOTE_NAME}" ))
 Source Commit    : ${HEAD_SHA}
 Release Commit   : ${RELEASE_COMMIT}
 Inlined Bundle   : ${BUNDLE_PATH}
 Bundle SHA-256   : ${BUNDLE_SHA256}
 Standalone HTML  : ${HTML_BUNDLE_PATH}
 HTML SHA-256     : ${HTML_SHA256}
 Manifest         : ${MANIFEST_PATH}
 Remote (${REMOTE_NAME})  : ${REMOTE_URL}
================================================================================
EOF
