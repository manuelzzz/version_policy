# Contributing to `version_policy`

Thank you for your interest in contributing to `version_policy`!

## Prerequisites

- **Dart SDK:** `^3.13.0` (matching the workspace `pubspec.yaml`)
- **Flutter SDK:** required only when running or analyzing [`packages/version_policy/example/flutter_app`](packages/version_policy/example/flutter_app/README.md)

## Local development workflow

1. Fork the repository and create a branch from `main`.
2. Install workspace dependencies from the repository root:
   ```bash
   dart pub get
   ```
3. Make your changes, keeping `version_policy` pure Dart (no Flutter, HTTP client, storage, or UI dependencies in the core package).
4. Run all local checks before committing:
   ```bash
   dart format --output=none --set-exit-if-changed .
   (cd packages/version_policy && dart analyze --fatal-infos && dart test && dart doc)
   ```
5. If you touched `packages/version_policy/example/flutter_app`, also validate it with Flutter:
   ```bash
   cd packages/version_policy/example/flutter_app
   flutter pub get
   flutter analyze --fatal-infos
   ```

## Branch naming

`main` is protected — all changes must be submitted via a Pull Request from a
branch named with the same prefix as [Conventional Commits](https://www.conventionalcommits.org/):

- `feat/<short-description>`
- `fix/<short-description>`
- `docs/<short-description>`
- `chore/<short-description>`
- `ci/<short-description>`
- `refactor/<short-description>`
- `test/<short-description>`

## Commit conventions

This repository follows [Conventional Commits](https://www.conventionalcommits.org/):

- `feat:` — new feature or public API capability
- `fix:` — bug fix
- `docs:` — documentation, README, dartdoc, or example updates
- `test:` — adding or updating tests
- `refactor:` — code restructuring without behavior changes
- `ci:` — CI/workflow changes
- `chore:` — maintenance, release preparation, or tooling

## Pull request guidelines

- Keep pull requests focused on a single concern.
- Add or update unit tests for any behavior change.
- Update dartdoc comments, `README.md`, and `CHANGELOG.md` when public behavior or APIs change.
- Ensure all CI checks (`test` and `flutter_example`) pass.

## Release checklist

1. Update `version` in `packages/<package_name>/pubspec.yaml` and add the corresponding section in `packages/<package_name>/CHANGELOG.md`, then merge the PR into `main`.
2. Run `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` (or `flutter analyze --fatal-infos`), `dart test` (or `flutter test`), and `dart doc` inside `packages/<package_name>`.
3. Run `dart pub publish --dry-run` (or `flutter pub publish --dry-run`) inside `packages/<package_name>` on a clean git working tree and verify **0 warnings**.
4. Tag the release on `main` with a package-prefixed tag and push it (`git tag <package_name>-vX.Y.Z && git push origin <package_name>-vX.Y.Z`, e.g. `version_policy-v0.1.1` or `version_policy_flutter-v0.1.0`). Pushing the tag automatically triggers [`.github/workflows/publish.yaml`](.github/workflows/publish.yaml) to publish via pub.dev OIDC and create the GitHub Release.
