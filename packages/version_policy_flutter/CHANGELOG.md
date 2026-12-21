# Changelog

## 0.1.0-dev

Initial development release. Core Flutter presentation layer over
`version_policy`:

- `VersionPolicyGate` — evaluates an async `UpdateResult` (or accepts a
  pre-computed result via `VersionPolicyGate.result`) and presents update
  prompts without blocking app startup on network failures (fail-open).
- `UpdateDialog` — default Material dialog for `UpdateRequirement.optional`
  (dismissible) and `UpdateRequirement.required` (non-dismissible with
  `PopScope(canPop: false)`).
- `VersionPolicyStrings` — immutable, `l10n`-friendly copy configuration.
