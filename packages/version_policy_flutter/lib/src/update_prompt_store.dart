import 'dart:async';

import 'package:version_policy/version_policy.dart';

/// Persists dismissal or snooze state for optional update prompts so
/// `VersionPolicyGate` can avoid repeatedly prompting for the same
/// [AppVersion].
///
/// Required updates (`UpdateRequirement.required`) are never suppressed by
/// an [UpdatePromptStore].
abstract interface class UpdatePromptStore {
  /// Returns `true` if optional prompts for [version] should currently be
  /// suppressed.
  FutureOr<bool> isSuppressed(AppVersion version);

  /// Records that the user dismissed an optional prompt for [version].
  FutureOr<void> recordDismissal(AppVersion version);
}

/// An in-memory [UpdatePromptStore] that remembers dismissed optional updates
/// for the current app session or for a configurable [snoozeDuration].
class InMemoryUpdatePromptStore implements UpdatePromptStore {
  /// Creates an [InMemoryUpdatePromptStore].
  ///
  /// When [snoozeDuration] is `null` (the default), a dismissed [AppVersion]
  /// stays suppressed for the lifetime of this store (until [clear] is called).
  /// When [snoozeDuration] is provided, prompts are suppressed until that
  /// duration has elapsed.
  ///
  /// An optional [clock] can be injected for deterministic testing.
  InMemoryUpdatePromptStore({this.snoozeDuration, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// Optional cooldown duration before prompting for a dismissed version again.
  final Duration? snoozeDuration;

  final DateTime Function() _clock;
  final Map<AppVersion, DateTime> _dismissedAt = {};

  @override
  bool isSuppressed(AppVersion version) {
    final dismissedAt = _dismissedAt[version];
    if (dismissedAt == null) {
      return false;
    }
    final snooze = snoozeDuration;
    if (snooze == null) {
      return true;
    }
    return _clock().difference(dismissedAt) < snooze;
  }

  @override
  void recordDismissal(AppVersion version) {
    _dismissedAt[version] = _clock();
  }

  /// Clears all recorded dismissals from memory.
  void clear() => _dismissedAt.clear();
}
