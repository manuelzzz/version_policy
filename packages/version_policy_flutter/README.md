# version_policy_flutter

[![pub package](https://img.shields.io/pub/v/version_policy_flutter.svg)](https://pub.dev/packages/version_policy_flutter)
[![pub points](https://img.shields.io/pub/points/version_policy_flutter)](https://pub.dev/packages/version_policy_flutter/score)
[![CI](https://github.com/manuelzzz/version_policy/actions/workflows/ci.yaml/badge.svg)](https://github.com/manuelzzz/version_policy/actions/workflows/ci.yaml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Flutter presentation layer for
[`version_policy`](https://pub.dev/packages/version_policy). It turns an
`UpdateResult` into ready-to-use optional or required update dialogs while
keeping your policy evaluation backend-agnostic.

## Features

- Works with **client-side** `VersionPolicyEngine` (Remote Config, static JSON)
  or **server-side** responses such as
  [VersionGate](https://github.com/manuelzzz/versiongate) (`GET /update-check`).
- Default Material `UpdateDialog` for `UpdateRequirement.optional`
  (dismissible) and `UpdateRequirement.required` (non-dismissible with
  `PopScope(canPop: false)`).
- Full `optionalBuilder` and `requiredBuilder` overrides for custom UI.
- `VersionPolicyStrings` for `l10n`-friendly copy customization.
- **Fail-open** by default when `evaluate` throws, so transient network
  errors never lock out users.

## Usage

### Async evaluation (`VersionPolicyGate`)

```dart
VersionPolicyGate(
  evaluate: () async {
    final releases = await fetchReleases();
    final engine = VersionPolicyEngine(releases: releases);
    return engine.evaluate(currentVersion: AppVersion.parse('1.0.0'));
  },
  onUpdate: (result) {
    // Open the App Store / Play Store listing.
  },
  onError: (error, stackTrace) {
    // Log the error; the app continues normally (fail-open).
  },
  child: const HomePage(),
)
```

### Pre-computed result (`VersionPolicyGate.result`)

If your state management already holds an `UpdateResult`:

```dart
VersionPolicyGate.result(
  result: updateResult,
  onUpdate: (result) => launchStore(),
  child: const HomePage(),
)
```

### Custom builders and strings

```dart
VersionPolicyGate.result(
  result: updateResult,
  onUpdate: (result) => launchStore(),
  strings: const VersionPolicyStrings(
    optionalTitle: 'New version available',
    updateButtonLabel: 'Upgrade now',
  ),
  optionalBuilder: (context, result, dismiss) => AlertDialog(
    title: Text('Update to ${result.latestVersion}?'),
    actions: [
      TextButton(onPressed: dismiss, child: const Text('Not now')),
      FilledButton(onPressed: () => launchStore(), child: const Text('Update')),
    ],
  ),
  child: const HomePage(),
)
```

### Re-checking on app resume & snoozing optional updates

Set `recheckOnResume: true` to silently re-evaluate the policy when the app
returns from the background (`AppLifecycleState.resumed`), optionally throttled
by `minRecheckInterval`.

Pass an `UpdatePromptStore` (such as `InMemoryUpdatePromptStore`) to avoid
repeatedly showing dismissed optional updates for the same version. Required
updates (`UpdateRequirement.required`) are never suppressed.

```dart
final promptStore = InMemoryUpdatePromptStore(
  snoozeDuration: const Duration(hours: 24),
);

VersionPolicyGate(
  evaluate: () async {
    final info = await PackageInfo.fromPlatform();
    final current = AppVersion.tryParse(info.version);
    if (current == null) {
      throw FormatException('Invalid app version: ${info.version}');
    }
    return engine.evaluate(currentVersion: current);
  },
  promptStore: promptStore,
  recheckOnResume: true,
  minRecheckInterval: const Duration(minutes: 15),
  onUpdate: (result) => launchStore(),
  child: const HomePage(),
)
```

To persist snooze state across app restarts, implement `UpdatePromptStore`
backed by `SharedPreferences` (or any key-value store):

```dart
class PrefsUpdatePromptStore implements UpdatePromptStore {
  PrefsUpdatePromptStore(this.prefs, {this.snoozeDuration});

  final SharedPreferences prefs;
  final Duration? snoozeDuration;

  @override
  bool isSuppressed(AppVersion version) {
    final millis = prefs.getInt('dismissed_$version');
    if (millis == null) return false;
    final snooze = snoozeDuration;
    if (snooze == null) return true;
    final dismissedAt = DateTime.fromMillisecondsSinceEpoch(millis);
    return DateTime.now().difference(dismissedAt) < snooze;
  }

  @override
  Future<void> recordDismissal(AppVersion version) =>
      prefs.setInt('dismissed_$version', DateTime.now().millisecondsSinceEpoch);
}
```

### Adaptive dialogs (Material & Cupertino)

By default (`dialogStyle: UpdateDialogStyle.adaptive`), `UpdateDialog` and
`VersionPolicyGate` render a `CupertinoAlertDialog` on iOS and macOS and a
Material `AlertDialog` on all other platforms. You can force either style with
`UpdateDialogStyle.cupertino` or `UpdateDialogStyle.material`:

```dart
VersionPolicyGate.result(
  result: updateResult,
  dialogStyle: UpdateDialogStyle.cupertino,
  onUpdate: (result) => launchStore(),
  child: const HomePage(),
)
```

### Integrating with VersionGate (server-side)

When using [VersionGate](https://github.com/manuelzzz/versiongate) to evaluate
update policies server-side, fetch `GET /update-check` inside `evaluate` and
map the JSON response into an `UpdateResult`:

```dart
VersionPolicyGate(
  recheckOnResume: true,
  minRecheckInterval: const Duration(minutes: 15),
  promptStore: InMemoryUpdatePromptStore(
    snoozeDuration: const Duration(hours: 24),
  ),
  evaluate: () async {
    final current = AppVersion.parse('1.2.0');
    final response = await http.get(
      Uri.parse(
        'https://versiongate.example.com/update-check'
        '?application_identifier=acme-app&version=$current',
      ),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final latestRaw =
        (body['latest_release'] as Map<String, dynamic>?)?['version']
            as String?;
    final latest =
        latestRaw != null ? AppVersion.parse(latestRaw) : current;

    final requirement = switch (body['action']) {
      'required' => UpdateRequirement.required,
      'optional' => UpdateRequirement.optional,
      _ => UpdateRequirement.none,
    };

    return UpdateResult(
      currentVersion: current,
      latestVersion: latest,
      requirement: requirement,
      triggeringVersion:
          requirement == UpdateRequirement.none ? null : latest,
    );
  },
  onUpdate: (result) => launchStore(),
  child: const HomePage(),
)
```

See [`example/lib/main.dart`](example/lib/main.dart) for a complete runnable
example.

## License

MIT — see [`LICENSE`](LICENSE).
