# Standalone Flutter Example

This example demonstrates how to use `version_policy` **client-side** in a
Flutter app without `VersionGate`.

The release list is evaluated locally by `VersionPolicyEngine`, and the UI
responds to `UpdateResult.requirement`:

- `UpdateRequirement.none` -> shows an up-to-date message
- `UpdateRequirement.optional` -> shows a dismissible dialog
- `UpdateRequirement.required` -> shows a non-dismissible dialog

For a **server-side** integration where a backend evaluates the policy and
clients only call `GET /update-check`, see the
[VersionGate](https://github.com/manuelzzz/versiongate) repository.

## Running

```bash
flutter pub get
flutter run
```
