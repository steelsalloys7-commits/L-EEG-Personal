# L-EEG-Personal

Offline, zero-secret Android app and local control room for EEG-band visualisation (SY4-EEG BlockMind & MetaEye-Void). Everything runs on the device or on `127.0.0.1`; the APK declares no `INTERNET` permission.

**Feature map:** [docs/features/index.html](./docs/features/index.html) is an interactive, searchable map of every feature.

## Current state

| Area | Status |
| :-- | :-- |
| Android app (Jetpack Compose, Room, GLSL) | compileSdk/targetSdk 36, minSdk 24, Gradle 9.3.1, AGP 9.1.1, JDK 17+ (CI uses 21) |
| Offline policy | No API keys, no Firebase, no root; inbound `api_key`/`secret`/`token`/`password` extras stripped |
| Local ODM server | `node server.cjs` on `127.0.0.1:8420` (`/api/health`, `/api/state`) |
| Telegram bridge | Off by default; read-only `/health` and `/status` |
| CI | `.github/workflows/android.yml` (build, unit test, seal, emulator install) and `.github/workflows/readme-watch.yml` (README checks) |

## Visual Engine Spotlight

**SY4-EEG Hex-Reflex & AGSL Chromatic Engine** (`shader/AxiomShaders.kt`, `ui/components/GlslViewport.kt`, `ui/components/ShaderEffectModifier.kt`)

- Four GLSL shader presets: Hex-Reflex Tunnel, Mandelbulb (~power 8), 3D Voronoi Lattice, and Crystal Neural.
- Compose Canvas viewport with orbital touch camera, Core Tension harmonic strings, and an open-aperture Cant O-Ring.
- Hardware AGSL `RuntimeShader` distortion (shear, barrel warp, RGB split) on Android 13+ (API 33+), with Canvas overlay fallback on API 24–32.
- Standalone interactive WebGL Crystal Neural visualization: [`docs/crystal-neural.html`](docs/crystal-neural.html).

## Safety model

- **Tripartite Authority Gate** ranks Moral (Ω) over Press/Media (Δ) over Institutional (◈). A static veto or missing human check gives `FORCE_DENY`; a clean pass gives `ALLOW_SIGN`.
- **Shield-Lowstack Policy** checks local paths, optional egress (off by default, https only, allowlisted) and inbound intents. All planes and the gate must pass.
- **Failstack**: a failed loadstate is quarantined and the outstatement stays denied until last-result tests pass.
- **Integrity**: SHA-256 and AES-256-GCM hashFact, with a parity manifest in the wiki.

## Quick start

```bash
node server.cjs                          # serves index.html and public/ on 127.0.0.1:8420
curl http://127.0.0.1:8420/api/health    # 200 ok or 503 unhealthy
./odm_stack_ctl.sh STATUS                # STATUS | ON | OFF | PREFLIGHT | TEST | RUN <cmd>
```

`RUN` needs the gate `ON` and an allowlisted command. Outside Termux the wrapper only simulates. A non-loopback `ODM_HOST` is refused unless `ODM_ALLOW_LAN=1`.

## Build and install

```bash
bash scripts/build_install.sh --check-only          # resolve dependencies
bash scripts/build_install.sh --tests               # unit tests + debug APK
bash scripts/build_install.sh --install adb         # or --install termux
bash scripts/verify_and_package.sh [--android]      # syntax, node tests, asset integrity, manifest policy
bash scripts/android_dev.sh all                     # what CI runs
```

Release builds need `KEYSTORE_PATH`, `STORE_PASSWORD` and `KEY_PASSWORD` from the environment; never commit them. Termux and proot deploys use `scripts/deploy_termux_proot.sh [start|stop|status|env]`.

## Documentation

- [Wiki home](./docs/index.html) (multi-page, hosted on GitHub Pages), [single-page wiki](./docs/wiki.html) (offline), [PDF](./docs/wiki.pdf) and [Markdown source](./docs/SHIELD_LOWSTACK_WIKI.md)
- [Local deploy](./docs/LOCAL_DEPLOY.md) and [deploy/README.md](./deploy/README.md)
- [Glossary](./docs/GLOSSARY.md) of project terms
- [Full specification](./SPECIFICATION.md) and [SECURITY.md](./SECURITY.md)
- [Terms](./TERMS_AND_CONDITIONS.md) and [Code of conduct](./CODE_OF_CONDUCT.md)

## Requesting features

1. Open an issue with the **Feature request** form; it applies the `computer` label.
2. The daily 8:00 run builds the request on its own `feat/issue-<n>-...` branch and opens a pull request that closes the issue.
3. The owner reviews the pull request and merges it.
4. Logs: the run comments on the issue with the pull request link, and the README watch check logs are in the pull request's **Checks** tab under [Actions](../../actions).
