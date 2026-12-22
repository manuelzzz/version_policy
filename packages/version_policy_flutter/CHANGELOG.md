# Changelog

## 0.2.0

- Added `UpdatePromptStore` interface and `InMemoryUpdatePromptStore` for
  session or timed snooze/dismissal of optional update prompts (required
  updates are never suppressed).
- Added `recheckOnResume`, `minRecheckInterval`, and `promptStore` to
  `VersionPolicyGate` to support silent re-evaluation on
  `AppLifecycleState.resumed`.
- Documented `SharedPreferences` persistence adapter and `package_info_plus`
  version discovery in `README.md`.

## 0.1.0

Initial release. Core Flutter presentation layer over
`version_policy`:

- `VersionPolicyGate` — evaluates an async `UpdateResult` (or accepts a
  pre-computed result via `VersionPolicyGate.result`) and presents update
  prompts without blocking app startup on network failures (fail-open).
- `UpdateDialog` — default Material dialog for `UpdateRequirement.optional`
  (dismissible) and `UpdateRequirement.required` (non-dismissible with
  `PopScope(canPop: false)`).
- `VersionPolicyStrings` — immutable, `l10n`-friendly copy configuration.
