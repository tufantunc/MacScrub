# Stack pack: swift — security
extends: core/skills/security/SKILL.md

## Stack-specific signals
- This app has no server, no database, no webview and no Keychain use. Its whole attack surface is: a CGEvent tap that sees every keystroke, one outbound `URLSession` call in `UpdateChecker`, and the release pipeline.
- **Event-tap data leaving the process.** The tap callback sees raw key events; anything that logs, stores, or transmits event contents (or `CGEventFlags`) is a keylogger. There must be no persistence or networking on that path.
- `UpdateChecker`: a non-HTTPS URL, a redirect followed to another host, or trusting response fields (`tag_name`, download URL) enough to open/execute them without validation.
- Release pipeline: a tag name or other attacker-influenceable value interpolated into the published Homebrew cask (Ruby that `brew` evaluates on every install), or into a `sed`/shell expression that renders it. Values must be constrained to a strict allowlist and fail closed.
- Secrets: an `AC_API_KEY`/certificate value committed, echoed into logs, or written where the built artifact could carry it; `set -x` in a step handling secrets.
- Accessibility (AX) trust used as an authorization signal for anything other than installing the tap.

## Stack-specific remedies
- Keep the tap callback free of I/O; HTTPS only and validate every field taken from a release payload; allowlist tag/version input before it reaches a rendered cask; keep secrets in step `env:` and never in a committed file.

## Stack-specific severity guidance
- Anything that could exfiltrate keystrokes: Critical.
- Attacker-influenceable value reaching the published cask: High.
- Secret in the repo or in a build artifact: Critical/High.
