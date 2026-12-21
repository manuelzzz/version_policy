# Contributing to `version_policy`

Thank you for your interest in contributing to `version_policy`!

## Prerequisites

- **Dart SDK:** `^3.13.0` (matching `pubspec.yaml`)
- **Flutter SDK:** required only when running or analyzing [`example/flutter_app`](example/flutter_app/README.md)

## Local development workflow

1. Fork the repository and create a branch from `main`.
2. Install dependencies:
   ```bash
   dart pub get
   ```
3. Make your changes, keeping `version_policy` pure Dart (no Flutter, HTTP client, storage, or UI dependencies in the core package).
4. Run all local checks before committing:
   ```bash
   dart format --output=none --set-exit-if-changed .
   dart analyze --fatal-infos
   dart test
   dart doc
   ```
5. If you touched `example/flutter_app`, also validate it with Flutter:
   ```bash
   cd example/flutter_app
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

1. Update `version` in `pubspec.yaml` and add the corresponding section in `CHANGELOG.md`.
2. Run `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos`, `dart test`, and `dart doc`.
3. Run `dart pub publish --dry-run` on a clean git working tree and verify **0 warnings**.
4. Publish (`dart pub publish`), tag the release (`git tag vX.Y.Z && git push origin vX.Y.Z`), and create the GitHub Release.
