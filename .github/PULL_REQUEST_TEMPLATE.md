## Summary

<!-- Describe what this pull request changes and why. -->

## Related issue

<!-- e.g. Closes #123 -->

## Type of change

- [ ] Bug fix
- [ ] New feature
- [ ] Documentation / examples
- [ ] Refactor / chore / CI

## Verification checklist

- [ ] `dart format --output=none --set-exit-if-changed .` passes
- [ ] `dart analyze --fatal-infos` passes in `packages/version_policy`
- [ ] `dart test` passes in `packages/version_policy`
- [ ] `cd packages/version_policy/example/flutter_app && flutter analyze --fatal-infos` passes (if Flutter example was modified)
- [ ] Public dartdoc comments, `README.md`, and `CHANGELOG.md` updated (if applicable)
