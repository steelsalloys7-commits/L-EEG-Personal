# Code of Conduct

This project handles biometric and forensic-style data. Contributors and automated agents follow these rules.

## Principles (precedence Ω > Δ > ◈)
1. **Ω Moral standard** – dignity, informed consent and the subject's own voice come first. No change may weaken them.
2. **Δ Semantic integrity** – wording and framing must not distort or stigmatize the people the data describes.
3. **◈ Institutional audit** – records stay chronologically consistent with an intact chain of custody.

## Expected conduct
- Be respectful and constructive in issues, reviews and commits.
- Keep the app local-first: no new network egress, API keys or cloud dependencies without an explicit, reviewed opt-in.
- Do not commit secrets, keystores or personal/biometric data.
- Do not weaken fail-closed behavior (static veto, human check, integrity verification) without maintainer approval.

## Integrity
- Release artifacts are verified with SHA-256 digests and APK signature checks (`scripts/android_dev.sh verify`).
- Any change to a security gate requires maintainer review.

## Reporting
Report conduct or security concerns as described in [SECURITY.md](SECURITY.md). Maintainers may remove contributions that violate this code.
