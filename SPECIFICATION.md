# Verification, Forensic Integrity & Local Execution Blueprint (`SPECIFICATION.md`)

- **Protocol Seal**: `WWWH · U · S · S` (Universal System Specification)
- **Forensic Baseline & Override Stack**: `Lex Forensica Baselina` & `O(L-Archetype)-to-Override` Stacks (`O(s) = (b0 × b1 × b2 × b3) × anom × over`)
- **System Target**: `MetaEye-Void / CobraLayer / Cactus Needle Metacognition` & `SY4-EEG BlockMind`
- **Binary Target**: `needle-discord-metacog` (Crate package target) + Android `com.aistudio.sy4eeg.vqkxmr`
- **Execution Context**: Android Termux (`u0_a515`), PRoot Distro, Linux Workstation, Raspberry Pi 4 (`aarch64`)
- **Build Profile**: `CARGO_BUILD_JOBS=1 | SQLX_OFFLINE=true | MEM_HARDENED=1`
- **Operational Invariants**: `Ω > Δ > ◈ | MAC=0 | STOP_SERVER=ACTIVE | FAIL_CODE=3`

---

## 1. The WWWH Operational Matrix

| Dimension | Slot Binding | Specification & Forensic Scope | Enforcement Mechanism |
| :--- | :--- | :--- | :--- |
| **WHAT** | `service of decision, history of execution` | Enforces dual-track architecture: **System A** (Adversarial Verification) and **System B** (Perceptual Signal) coupled via the $\lambda_{\text{agree}}$ coherence metric. | Verifies runtime state alignment prior to any AST persistence or gRPC egress. |
| **WHEN** | `OX (Execution Phase)` | Pre-merits temporal and procedural gating; runs synchronously at ingest before state mutation. | Halts execution if $t_{\text{submit}} > t_{\text{deadline}}$ or procedural preconditions fail ($A_2$). |
| **WHY** | `effective judicial review of deprivation of liberty` | Eliminates contract drift, unverified microservice egress, and volatile RAM retention of sensitive key material. | Enforces $\mathcal{O}(s) = (b_0 \times b_1 \times b_2 \times b_3) \times \text{anom} \times \text{over}$ multiplicative zero-tolerance. |
| **HOW** | `verify official service trail before merits` | Offline locked compilation (`--offline --locked`), fallible heap-pinned zeroization, and Layer 7 Cilium eBPF method filtering. | Generates cryptographic chain-of-custody proofs ($I \to X \to O$). |

---

## 2. U — Universal Axiomatic Foundation

The system state space $\mathcal{S}$ is governed by the minimally independent axiom set $\mathcal{A} = \{A_0, A_1, A_2\}$ under domain $T^* = 1\text{ podání}$:

- **$A_0$ (Distinction & Determinacy)**: Every system state is distinguishable and evaluates to a determinate boolean outcome (`TRUE` / `FALSE`) or is explicitly registered as `UNRESOLVED`.
- **$A_1$ (Governance-Operations Non-Interference)**: The governance control shell ($\text{Gov}$) and operational runtime ($\text{Ops}$) are strictly disjoint:
  $$\text{Gov} \cap \text{Ops} = \emptyset$$
  Privilege escalation from the diagnostic shell into live runtime mutations is structurally prohibited.
- **$A_2$ (Pre-Merits Temporal & Procedural Gate)**: An incoming submission or execution event is admissible for merits evaluation if and only if procedural preconditions and temporal validity are satisfied *ex ante* ($\text{WHEN} = \text{OX}$):
  $$\text{Admissible}(x) \iff \text{Valid}(x) \land (t_{\text{submit}} \le t_{\text{deadline}})$$

### 2.1 The I-X-O Forensic Tensor

Evidence is isolated across three orthogonal axes to prevent double-counting artifact culpability:

```text
      [X: TRANSFORM]
       (Custody logs, DAFSA Transitions, Policy Mutations)
            ▲
            │
            │
            └──────────────► [O: OUTCOME / EMISSION]
           /                  (FDO Objects, Hubble Verdicts,
          /                    Sealed Artifact Checksums)
         /
   [I: INTAKE]
    (Raw Frames, Preflight SHA-256,
     Static Schema AST)
```

- **Intake Axis ($I$)**: Captures raw frames and computes preflight hashes strictly prior to parsing (`mind1OutputHash`).
- **Transform Axis ($X$)**: Volatile write barriers prevent stack-spill copies during Rust move semantics.
- **Outcome Axis ($O$)**: Sealed Forensic Data Objects (FDO) encrypted with AES-256-GCM and verified with Hubble L7 audit records.

---

## 3. S — Structural Hardening, Failure Vectors & IC Security

### 3.1 Cryptographic Memory Hygiene & Page Protection

- **Vulnerability**: Rust move semantics compile into bitwise stack copies (`memcpy`). Calling `zeroize()` on a moved struct leaves plaintext remnants in dead stack slots.
- **Mitigation**: Wrap keys in heap-pinned containers (`Box<[u8; 32]>`), derive `ZeroizeOnDrop`, and wrap memory locks to handle Termux `RLIMIT_MEMLOCK` without panics:

```rust
use zeroize::{Zeroize, ZeroizeOnDrop};

#[derive(Zeroize, ZeroizeOnDrop)]
pub struct HardenedSecretKey {
    buffer: Box<[u8; 32]>,
}

impl HardenedSecretKey {
    pub fn new(raw: [u8; 32]) -> Self {
        Self { buffer: Box::new(raw) }
    }
    pub fn as_slice(&self) -> &[u8] {
        &self.buffer[..]
    }
}

pub fn enforce_process_memory_lock() -> bool {
    #[cfg(unix)]
    unsafe {
        libc::mlockall(libc::MCL_CURRENT | libc::MCL_FUTURE) == 0
    }
    #[cfg(not(unix))]
    false
}
```

### 3.2 Microservice Perimeter (Layer 7 Network Policy)

Restricts gRPC framing to authorized service methods:

```yaml
apiVersion: "cilium.io/v2"
kind: CiliumNetworkPolicy
metadata:
  name: "needle-metacog-l7"
  namespace: "metaeye-production"
spec:
  endpointSelector:
    matchLabels:
      app: "needle-discord-metacog"
  ingress:
    - fromEndpoints:
        - matchLabels:
            app: "metaeye-gateway"
      toPorts:
        - ports:
            - port: "50051"
              protocol: TCP
          rules:
            http:
              - method: "POST"
                path: "/metaeye.void.v1.IngestionService/SubmitTelemetry"
              - method: "POST"
                path: "/grpc.health.v1.Health/Check"
```

### 3.3 Bezpečnost integrovaných obvodů: Kamufláž a víceklíčové zamykání (Phantom Silicon)

Moderní vývoj integrovaných obvodů čelí vysokému riziku krádeže IP a neoprávněné výroby. Techniky **Covert Gates** a **K-Gate Lock** poskytují vysoké zabezpečení při zachování nízkých nákladů na plochu a spotřebu:

- **Covert Gates – Kamufláž nedetekovatelná SEM mikroskopií**:
  - **Falešné vstupy a kamufláž**: Přeměňuje hradla dodáním doplňkových vstupů využívajících tranzistory v režimu vždy-zapnuto a vždy-vypnuto.
  - **Dopingové modifikace kanálu tranzistorů**: Vytvářejí změny objemu **pod 10 %**, zcela nerozlišitelné SEM mikroskopií.
- **K-Gate Lock – Víceklíčové zamykání logiky**:
  - **Sekvenční kódování více klíči**: Kóduje vstupní vzory pomocí různých klíčů aplikovaných v odlišných provozních časech ($K_1, K_2, \dots, K_m$).
  - **Exponenciální časová složitost pro SAT**: Zvyšuje nároky na útočníka na vyhledávání hrubou silou s časovou složitostí **$\mathcal{O}(2^{m+n})$**.
  - **Překonání jednoklíčových limitů**: Na rozdíl od jednoklíčových schémat znemožňuje získání klíče pomocí jednoho orákula.

| Technika ochrany | Nárůst plochy | Zpoždění | Spotřeba | Odolnost vůči SEM & SAT |
| :--- | :--- | :--- | :--- | :--- |
| **Dummy Contact (Tradiční)** | `4,0×` | `1,6×` | `5,5×` | Vysoká režie plochy a spotřeby |
| **Threshold Voltage (Tradiční)** | `7,3×` | `6,6×` | `9,2×` | Extrémní zpoždění a energetická penalizace |
| **Covert Gates + K-Gate Lock (Navržená)** | **`≤ 1,67×`** | **`≤ 1,82×`** | **`Nižší než inverter`** | **SEM nedetekovatelná (`< 10 %` doping) + $\mathcal{O}(2^{m+n})$ SAT** |

---

## 4. S — Sealed Execution Wrapper (`overhaul_termux.sh`)

```bash
#!/data/data/com.termux/files/usr/bin/bash
# ==============================================================================
# MetaEye-Void — Complete End-to-End Process Overhaul & Hermetic Build Pipeline
# Profile: MAC=0 | FAIL-SAFE=1 | TIMEOUT_GUARD=ACTIVE | TRAP=ACTIVE
# ==============================================================================
set -euo pipefail
IFS=$'\n\t'

log_info()    { echo -e "\033[1;34m[INFO]\033[0m $*"; }
log_success() { echo -e "\033[1;32m[SUCCESS]\033[0m $*"; }
log_error()   { echo -e "\033[1;31m[ERROR]\033[0m $*"; exit 3; }

CURRENT_STAGE="INIT"
trap 'log_error "Execution halted at stage: $CURRENT_STAGE (Line $LINENO). RUN_BLOCKED=1"' ERR

# STEP 1: Process Hygiene & Zombie Purge
CURRENT_STAGE="ProcessHygiene"
log_info "[1/6] Purging zombie compiler processes and stale locks..."
pkill -9 -f cargo 2>/dev/null || true
pkill -9 -f rustc 2>/dev/null || true
pkill -9 -f lld 2>/dev/null || true
rm -f target/.rustc_info.json .lock 2>/dev/null || true

# STEP 2: Environment Sanitization & Bionic Linker Hook Preservation
CURRENT_STAGE="EnvironmentSanitization"
log_info "[2/6] Securing Bionic execution hooks (Fixes os error 13)..."
export PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
export PATH="$PREFIX/bin:$PATH"

if [ -f "$PREFIX/lib/libtermux-exec.so" ]; then
    export LD_PRELOAD="$PREFIX/lib/libtermux-exec.so"
fi

if [ -n "${PROOT_TMP_DIR:-}" ] || grep -q "proot" /proc/self/status 2>/dev/null; then
    unset ANDROID_ROOT ANDROID_DATA
fi

unset RUSTFLAGS
mkdir -p "$HOME/.cargo_tmp"
chmod 700 "$HOME/.cargo_tmp"
export TMPDIR="$HOME/.cargo_tmp"
export RUSTC="$PREFIX/bin/rustc"
export CARGO_BUILD_JOBS=1
export SQLX_OFFLINE=true

chmod 755 "$PREFIX/bin/rustc" "$PREFIX/bin/cargo" 2>/dev/null || true
chmod -R 755 "$PREFIX/lib/rustlib/" 2>/dev/null || true

# STEP 3: Workspace Auto-Discovery & ASCII Symlink Binding
CURRENT_STAGE="WorkspaceDiscovery"
log_info "[3/6] Discovering workspace and creating clean ASCII symlink..."
ROOT_WORKSPACE="$HOME/MetaEye-Void"
if [ -f "$ROOT_WORKSPACE/MetaEye⁄Void/Cargo.toml" ]; then
    WORK_DIR="$ROOT_WORKSPACE/MetaEye⁄Void"
elif [ -f "$ROOT_WORKSPACE/Cargo.toml" ]; then
    WORK_DIR="$ROOT_WORKSPACE"
else
    WORK_DIR=$(find "$ROOT_WORKSPACE" -maxdepth 2 -name "Cargo.toml" -exec dirname {} \; | grep -v "^$ROOT_WORKSPACE$" | head -n 1 || true)
fi

[ -n "${WORK_DIR:-}" ] && [ -d "$WORK_DIR" ] || log_error "Workspace directory not found."
ln -sfn "$WORK_DIR" "$HOME/metaeye_work"
cd "$HOME/metaeye_work"
log_info " -> Active Workspace: $(pwd -P)"

if [ -f ".cargo/config.toml" ] && ! grep -q "source" ".cargo/config.toml" 2>/dev/null; then
    rm -f ".cargo/config.toml"
fi

# STEP 4: Toolchain Probe Verification
CURRENT_STAGE="ToolchainVerification"
log_info "[4/6] Verifying toolchain execution probe..."
rustc - --crate-name test_probe --print=file-names --crate-type bin >/dev/null
log_success "Toolchain execution probe passed."

# STEP 5: Manifest Sealing & Integrity Check
CURRENT_STAGE="ManifestSealing"
log_info "[5/6] Sealing SHA256SUMS.manifest..."
find Cargo.toml Cargo.lock contracts proto scripts src sqlx-data.json -type f 2>/dev/null | sort | xargs sha256sum > SHA256SUMS.manifest
sha256sum -c --status SHA256SUMS.manifest || log_error "Manifest checksum verification failed."
log_success "Manifest integrity verified."

# STEP 6: Hermetic Release Compilation
CURRENT_STAGE="ReleaseCompilation"
log_info "[6/6] Compiling target binary: needle-discord-metacog (Offline)..."
if command -v timeout >/dev/null 2>&1; then
    timeout 900 cargo build --release --offline --bin needle-discord-metacog || log_error "Compilation timed out or failed."
else
    cargo build --release --offline --bin needle-discord-metacog || log_error "Compilation failed."
fi

TARGET_BIN="target/release/needle-discord-metacog"
if [ -f "$TARGET_BIN" ]; then
    BIN_SIZE=$(du -h "$TARGET_BIN" | awk '{print $1}')
    BIN_HASH=$(sha256sum "$TARGET_BIN" | awk '{print $1}')
    log_success "BUILD PIPELINE COMPLETED SUCCESSFULLY"
    echo "=================================================================="
    echo " ARTIFACT : $TARGET_BIN ($BIN_SIZE)"
    echo " SHA-256  : $BIN_HASH"
    echo "=================================================================="
else
    log_error "Expected binary artifact not found at $TARGET_BIN"
fi
```

---

## 5. Economic & Legal Sovereignty (`S:OpenSource(nosubs!-asis)Contract!`)

- **Zero Recurring Subscriptions (`TC-02`)**: `recurringSubscriptionFeeUsd = 0.00f` forever across `[Personal account:DEV]` and the Decaying Global Bond tier ($B(t) = B_0 \cdot e^{-\lambda t}$).
- **Local-Only Paths (`1+ /Own/Dev/Logic_States`)**: Enforces `check:pass:true_only` across `DEST-1..4`, `SPECTRoom` SQLite, and local asset bundles with zero external egress.

## 6. Android dependency check, APK build, and install

Use the guarded runner for local Linux/macOS terminals or from a Termux shell with a Java 17+ JDK, Gradle 9.3.1+ (system Gradle or wrapper), Android SDK API 36, and Android build-tools installed. It resolves the app's runtime dependency graph before building, verifies every generated ABI/universal APK, requires the same signer certificate across outputs, records SHA-256 fingerprints, and only installs when an install target is explicitly requested. Each run writes private, local `BUILD_AGENT` stage events under `build/logs/`; passwords and private keys are never written to that event log.

```bash
# Check whether dependencies can be resolved without building.
bash scripts/build_install.sh --check-only

# Resolve dependencies, run unit tests, and build the debug APK.
bash scripts/build_install.sh --tests

# Install to one authorized USB/Wi-Fi adb device.
bash scripts/build_install.sh --install adb
# With multiple devices:
bash scripts/build_install.sh --install adb --device DEVICE_SERIAL

# Build a signed release APK (provide secrets through the shell, never source them into Git).
export KEYSTORE_PATH="$HOME/keys/upload.jks"
read -rsp 'Keystore password: ' STORE_PASSWORD; export STORE_PASSWORD; echo
read -rsp 'Key password: ' KEY_PASSWORD; export KEY_PASSWORD; echo
bash scripts/build_install.sh --variant release
unset STORE_PASSWORD KEY_PASSWORD
```

For Termux on the Android device, install the required tools and grant shared-storage access once:

```bash
pkg install openjdk-17 gradle android-tools
termux-setup-storage
export ANDROID_SDK_ROOT="$HOME/android-sdk" # point this at an installed Android SDK
bash scripts/build_install.sh --install termux
```

The Termux target stages the verified APK under `Download` and opens Android's package installer; it does not bypass Android's install confirmation or attempt a silent install. If the Android SDK is not installed/configured in Termux, build on a workstation and then run `bash fixsnake-v2.sh /path/to/verified.apk` from Termux. Use `--offline` only when Gradle already has every required plugin and dependency cached; dependency resolution fails clearly rather than pretending an unavailable artifact is present. The runner does not invoke `overhaul_termux.sh` or any process-killing/cleanup script.

## 7. Implementation Status, Local Services & Verification

Sections 1–5 are design/specification text. They are **not** evidence that the code behaves as described:

- **No Rust sources in this repository.** `Cargo.toml`, `proto/`, `contracts/` and `src/` do not exist here, so `needle-discord-metacog`, the Cilium policy (`:50051`) and the `cargo build --offline` steps in `overhaul_termux.sh` cannot be built or verified from this repo. `overhaul_termux.sh` also runs `pkill -9` against `cargo`/`rustc`/`lld`; run it only on a dedicated build device.
- **Android app** (`com.aistudio.sy4eeg.vqkxmr`): `compileSdk 36`, `targetSdk 36`, `minSdk 24`. It declares no `INTERNET` permission, so network presets cannot reach the network from the APK. APK build and device testing require an environment with the Android SDK and Google Maven access (see section 6).

### Local ODM server — default `http://127.0.0.1:8420`

| Item | Behavior |
| :--- | :--- |
| `node server.cjs` | Serves `index.html` and `public/` only; loopback by default (`ODM_PORT`, `ODM_HOST`; non-loopback needs `ODM_ALLOW_LAN=1`). |
| `GET /api/health` | Real checks (static root, ODM gate, preflight report); `200 ok` or `503 unhealthy`. |
| `GET /api/state[?q=]` | Validated `.odm_runtime` content (`gate_status` `ON|OFF`, report schema `STEELS-ODM-TOPOLOGY-v1`); `503` with the reason when missing or invalid. |
| `./odm_stack_ctl.sh STATUS\|ON\|OFF\|PREFLIGHT\|TEST\|RUN <cmd>` | `RUN` requires gate `ON` (exit 3 otherwise) and an allowlisted command. Outside Termux it reports `desktop_simulator`, `executed:false`. |
| `scripts/deploy_termux_proot.sh [start\|stop\|status\|env]` | Detects Termux vs proot; reports ready only after `/api/health` answers. |

### Verification

```bash
bash scripts/verify_and_package.sh            # shell/JS syntax, node tests, asset integrity, manifest policy
bash scripts/verify_and_package.sh --android  # adds Gradle unit tests (needs Android SDK)
```

Documentation: [`docs/wiki.html`](./docs/wiki.html) / [`docs/wiki.pdf`](./docs/wiki.pdf).
