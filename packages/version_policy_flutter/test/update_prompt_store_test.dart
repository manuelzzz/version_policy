import 'package:flutter_test/flutter_test.dart';
import 'package:version_policy/version_policy.dart';
import 'package:version_policy_flutter/version_policy_flutter.dart';

void main() {
  group('InMemoryUpdatePromptStore', () {
    test('session dismissal suppresses only the dismissed version', () {
      final store = InMemoryUpdatePromptStore();
      final v11 = AppVersion.parse('1.1.0');
      final v12 = AppVersion.parse('1.2.0');

      expect(store.isSuppressed(v11), isFalse);

      store.recordDismissal(v11);

      expect(store.isSuppressed(v11), isTrue);
      expect(store.isSuppressed(v12), isFalse);

      store.clear();
      expect(store.isSuppressed(v11), isFalse);
    });

    test('timed snooze expires after snoozeDuration elapses', () {
      var now = DateTime(2026, 1, 1, 12, 0);
      final store = InMemoryUpdatePromptStore(
        snoozeDuration: const Duration(hours: 24),
        clock: () => now,
      );
      final v11 = AppVersion.parse('1.1.0');

      store.recordDismissal(v11);
      expect(store.isSuppressed(v11), isTrue);

      now = now.add(const Duration(hours: 23, minutes: 59));
      expect(store.isSuppressed(v11), isTrue);

      now = now.add(const Duration(minutes: 1));
      expect(store.isSuppressed(v11), isFalse);
    });
  });
}
