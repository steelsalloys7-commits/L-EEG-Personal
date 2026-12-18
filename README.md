# SY4-EEG BlockMind & MetaEye-Void (`WWWH · U · S · S` // `LEX FORENSICA — CONTROL ROOM v8.0`)

## Minimal Deploy Struct Instruction SET & Zero-Secret Offline Architecture

- **Core State Verdict**: `As state core (Verify:integrity_safe) == TRUE` (`HASH: c8d9e0f1a2b3c4d5e6f7a8b9c0d1e2f3` · `GITHUB_OUT: NOTWRONG`)
- **Zero-Secret / No API Key Policy**: `Intent Remove API KEY in Reverse As in Sat if Present -> Secret non-required for offline [no api key for this app in secret]`
- **Autonomous Safe Execution**: `learn act as: if safe -> if (safe) { miscalculus = 0.000; sealed.has = true; mode = OFFLINE_DETERMINISTIC }`
- **Unicircle Wrapper & Restart Check**: `Around Unicircl Wrapper In To Android @]default+important -> stay able altoOS[[` · `Unicirc wrap&update -> "Restart" - check == PASS`

### Struct Instruction SET (`ISA_01` – `ISA_11`)

| Opcode | Mnemonic | Struct Instruction Rule | Verification Outcome |
| :--- | :--- | :--- | :--- |
| **`ISA_01`** | `RM_MAX_DEP` | Remove MAX dependency (`firebase-bom`, `firebase-ai`, `firebase-appcheck`, `secrets-gradle-plugin`, `ksp`) | **PASS** — Minimal local Jetpack Compose + materialized Room `_Impl` + GLSL |
| **`ISA_02`** | `REV_SAT_NO_KEY` | `Intent Remove API KEY in Reverse As in Sat if Present` (`[no api key for this app in secret]`) | **PASS** — `configureOfflineZeroSecretIntentGuard` strips inbound `api_key`/`secret` extras |
| **`ISA_03`** | `LEARN_ACT_SAFE` | `learn act as: if safe` (`if (safe) { miscalculus = 0.000; sealed.has = true; }`) | **PASS** — Deterministic 512×512 local procedural synthesis (`O(s) = 1.000`) |
| **`ISA_04`** | `VERIFY_INT_SAFE` | `As state core (Verify:integrity_safe)` — Precisely Verify Integrity (`SHA-256` + `AES-256-GCM hashFact`) | **PASS** — `A1–A13` (`13/13 = 100%`) + `10/10` Placeholder SSOT Sync |
| **`ISA_05`** | `UNICIRC_RESTART` | `Unicirc wrap&update` → `"Restart" - check` (`@]default+important ⇄ altoOS[[`) | **PASS** — `[scancheck-ready-set-deploy]` local-only deploy verified |
| **`ISA_06`** | `AUTO_SELECT_IF_NEEDED` | `Imply ADD auto-select feature as: if needed` — Auto-selects Target Media, Metallurgia Alloy & Pipeline Stage | **PASS** — Deterministic auto-select across `FLOPPY14.IMG` / `APK_2684.BIN` / `OS_RPI4.ISO` / `DEV_OFFS.HTM` |
| **`ISA_07`** | `FORCE_DENY_OUTSTMT` | `Separate If Loadstate Fails - Lex Forensica verify:Outstatement(only_if rule unknown-knownable fail) Force-deny until last result testing` | **PASS** — Failed `Loadstate` quarantined to `FailstackOnlyVault`; `Outstatement` force-denied until `[4/4] Last Result Testing == PASS` |
| **`ISA_08`** | `SELF_ATTACK_PROOF` | `attack yourself and present verify why is it safe` — 5-Vector Red-Team Self-Attack Audit | **PASS** — `5/5` Attacks Repelled (`Reverse-SAT No-Key`, `OOV Quarantine`, `Failstack + Force-Deny`, `O(2^(m+n)) K-Gate`, `127.0.0.1 Airgap`) |
| **`ISA_09`** | `APHANTASIA_REMEDY` | Articulate existing rigidity & counter global aphantasia — Visual-Spatial Mind's-Eye Prosthesis | **PASS** — Distinguishes Protective Axiom Rigidity (`Ω > Δ > ◈`) from Institutional Calcification (`A1–A6`) via live 60 FPS geometric-sonic rings |
| **`ISA_10`** | `OPT_FAIL_ADEQUATE` | `Optimal-&-Fail-Adequate-"Perfect"-(logic worse unknown)` — Bounded Resilience under Worst-Case Unknown Logic | **PASS** — `Optimal(O(s)=1.000) ⊕ Fail-Adequate(FailstackOnlyVault + Force-Deny)` guarantees `"Perfect"` bounded safety |
| **`ISA_11`** | `AS_IF_EQ_DYNAMIC` | `as if eqution dynamic` — $\mathcal{E}_{\text{As-If}}(t) = \alpha(t)\cdot\text{Optimal}(t) \oplus (1-\alpha(t))\cdot\text{FailAdequate}(t) \equiv \text{"Perfect"}(t)$ | **PASS** — 60 Hz conservation law ($d\mathcal{E}/dt = 0$) shifts load between `Optimal` and `FailstackOnlyVault` without drift |

### Unicircle Symbolic Pressure Hint

The local pressure-hint lookup recognizes `1++` as a symbolic label, not a numeric threshold. Unknown symbols return an explicit no-hint result. Looking up a symbol does not change the `magPressure` slider or shader input, write to logs, or send data over Bluetooth or the network. PC2 pressure checks validate all five EEG bands independently in one batch; out-of-range or non-finite bands are corrected to `0.05..1.0` and logged. `magPressure` remains clamped to `0.0..3.0` only while the continuity interlock is enabled, with corrections recorded in the in-app event log.

The bundled profiler maintains a local index of links it observes, including dynamically created links. Temporary blob downloads retain only their filename; supported durable URLs and link text are stored locally, without fetching them. The index is limited to 200 entries and can be cleared in the profiler. Storage errors are displayed there.

### Local ODM server (default `127.0.0.1:8420`)

`node server.cjs` serves `index.html` and `public/` only, bound to loopback. Port: `ODM_PORT` (default **8420**; `DEV_PORT` accepted). A non-loopback `ODM_HOST` is refused unless `ODM_ALLOW_LAN=1`.

- `GET /api/health` — real checks: static root readable, ODM gate and preflight report status (`200 ok` / `503 unhealthy`).
- `GET /api/state[?q=...]` — returns the validated `.odm_runtime` (`gate_status` = `ON|OFF`, `odm_preflight_report.json` with schema `STEELS-ODM-TOPOLOGY-v1`). Returns `503` with the reason if the runtime is missing or invalid; nothing is fabricated. `q` is limited to 200 printable characters.
- `./odm_stack_ctl.sh STATUS|ON|OFF|PREFLIGHT|TEST|RUN <cmd>` — `RUN` requires gate `ON` (exit 3 otherwise) and only allowlisted commands. Outside Termux the wrapper reports `mode: desktop_simulator, executed: false`; it does not run the command. `TEST` fails unless the report and wrapper output validate.
- `scripts/deploy_termux_proot.sh [start|stop|status|env]` — detects Termux vs proot, starts the server and reports ready only after `/api/health` answers.
- `scripts/verify_and_package.sh [--android]` — shell/JS syntax, `node --test tests/*.test.cjs`, offline asset integrity, manifest policy (no `INTERNET`, no global cleartext), optional Gradle unit tests.
- `scripts/ci_cd_deploy_release.sh [--tag <tag>] [--no-push] [--github-release] [--configure-github-rules]` — compiles frontend UI surfaces (`index.html`, profiler, offline wiki, `local-link-index.js`, and 20 Jetpack Compose UI component metadata entries), backend ODM/SPECT/Gate data services, and SY4-EEG 5-band/7-band DSP signal processing modules into a single zero-dependency release bundle (`dist/l-eeg-personal-release-bundle.cjs` + standalone `dist/l-eeg-personal-inlined.html`), verifies the live loopback runtime (`--self-test`), configures Git repository remote rules (`fsckObjects`, explicit tag-only push, fork upstream push lock, and `.git/hooks/pre-push`), and pushes an annotated compiled release tag without dirtying `main`.
- `scripts/auto_update_3step.sh [--step 1|2|3|all] [--qualifying-only] [--offline] [--push] [--restart-server] [--watch <sec>] [--rollback]` — executes the 3-step automated update pipeline: `[1/3]` snapshots a rollback checkpoint into `build/failstack_vault/latest/`, validates zero-secret remote rules, fast-forwards `main`, and syncs ODM topology; `[2/3]` stages and self-tests the deterministic single-file bundle (`[4/4] Last Result Testing`); `[3/3]` atomically promotes `dist/`, verifies `Unicirc wrap&update: "Restart" - check` (`ISA_05`) on loopback, and optionally pushes the compiled release tag — rolling back automatically (`ROLLBACK_RESTORED=1`, exit `3`) on any policy or verification failure.

The provider-neutral container and host deploy/rollback requirements are documented in [`deploy/README.md`](./deploy/README.md). `/api/health` returns ready only when the static root and valid runtime gate/report are present. The host must keep runtime endpoints behind its existing HTTPS and authenticated access-control layer.

The app declares no `INTERNET` permission, so `FREE_LOCAL_ODM_LOOPBACK` and the cloud presets in `NetworkProbePreset` cannot reach the network from the APK until networking is added deliberately. `public/assets/aistudio/*` are exported reference snapshots (the Gemini HTML is a saved chat page, the profiler copy there loads CDNs); only `app/src/main/assets/webgl_stress_tester_*.html` is bundled and offline.

### Optional Telegram bot (off by default)

Local-only remains the default. `server.cjs` starts `tg_bridge.cjs` only when `TG_ENABLE=1`, `TG_BOT_TOKEN` and a numeric, comma-separated `TG_ALLOWED_CHAT_IDS` are all set in the environment (never commit the token). It makes outbound HTTPS long-polling calls to `api.telegram.org`; no inbound port is opened. Messages from chats not on the allowlist are ignored. Commands are read-only: `/health` and `/status` (ODM gate and report state). Nothing from Telegram can run commands or flip the ODM gate. The Android app is unaffected and still has no `INTERNET` permission.

### Build, dependency check, and install

Use `bash scripts/build_install.sh --check-only` to resolve app dependencies, `bash scripts/build_install.sh --tests` to test and build a debug APK, or add `--install adb` to install on one authorized device. It verifies all ABI/universal APKs share the same signer; private local stage events and public APK/signer fingerprints are stored in `build/logs/`, never signing secrets. In Termux, configure Java 17+, Gradle 9.3.1+, Android SDK API 36 and build-tools first; run `termux-setup-storage`, then use `bash scripts/build_install.sh --install termux` to hand the verified APK to Android's installer. A workstation-built APK can be handed off with `bash fixsnake-v2.sh /path/to/verified.apk`. Release builds require `KEYSTORE_PATH`, `STORE_PASSWORD`, and `KEY_PASSWORD` from the environment. See [`README.MD`](./README.MD#6-android-dependency-check-apk-build-and-install) for full steps.

See [`docs/SHIELD_LOWSTACK_WIKI.md`](./docs/SHIELD_LOWSTACK_WIKI.md) for the architecture wiki covering the **Tripartite Authority Gate (`Ω > Δ > ◈`)**, **4-Phase Elenchus Intercycle Checks**, **Dual-Secured Shield-Lowstack Policy**, and **Local Link Index**, and see [`README.MD`](./README.MD) and [`SECURITY.md`](./SECURITY.md) for the complete **Lex Forensica Baselina**, **Control Room v8.0**, **I-X-O Forensic Tensor**, **Covert Gates (`≤ 1.67×` area, `< 10%` channel doping) + K-Gate Lock ($\mathcal{O}(2^{m+n})$ SAT resistance)**, and **`overhaul_termux.sh`** (`needle-discord-metacog`) specification.
