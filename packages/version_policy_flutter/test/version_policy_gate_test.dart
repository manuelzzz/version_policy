import 'dart:async';

// Keep `package:flutter/material.dart` for compatibility across Flutter 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:version_policy/version_policy.dart';
import 'package:version_policy_flutter/version_policy_flutter.dart';

void main() {
  group('VersionPolicyGate', () {
    testWidgets('shows no dialog when requirement is none', (tester) async {
      final result = UpdateResult(
        currentVersion: AppVersion.parse('1.0.0'),
        latestVersion: AppVersion.parse('1.0.0'),
        requirement: UpdateRequirement.none,
        triggeringVersion: null,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: VersionPolicyGate.result(
            result: result,
            onUpdate: (_) {},
            child: const Text('Home'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets(
      'shows dismissible dialog for optional update and invokes onUpdate',
      (tester) async {
        UpdateResult? updatedWith;
        final result = UpdateResult(
          currentVersion: AppVersion.parse('1.0.0'),
          latestVersion: AppVersion.parse('1.1.0'),
          requirement: UpdateRequirement.optional,
          triggeringVersion: AppVersion.parse('1.1.0'),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: VersionPolicyGate.result(
              result: result,
              onUpdate: (r) => updatedWith = r,
              child: const Text('Home'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Update available'), findsOneWidget);

        await tester.tap(find.text('Update'));
        expect(updatedWith, equals(result));

        await tester.tap(find.text('Later'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
      },
    );

    testWidgets(
      'shows non-dismissible dialog with PopScope(canPop: false) for required update',
      (tester) async {
        UpdateResult? updatedWith;
        final result = UpdateResult(
          currentVersion: AppVersion.parse('1.0.0'),
          latestVersion: AppVersion.parse('1.3.0'),
          requirement: UpdateRequirement.required,
          triggeringVersion: AppVersion.parse('1.2.0'),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: VersionPolicyGate.result(
              result: result,
              onUpdate: (r) => updatedWith = r,
              child: const Text('Home'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Update required'), findsOneWidget);
        expect(find.text('Later'), findsNothing);

        final popScope = tester.widget<PopScope>(find.byType(PopScope));
        expect(popScope.canPop, isFalse);

        // Tapping outside the dialog barrier must not dismiss a required dialog.
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(find.text('Update required'), findsOneWidget);

        await tester.tap(find.text('Update'));
        expect(updatedWith, equals(result));
      },
    );

    testWidgets('supports custom optionalBuilder with dismiss callback', (
      tester,
    ) async {
      final result = UpdateResult(
        currentVersion: AppVersion.parse('1.0.0'),
        latestVersion: AppVersion.parse('1.1.0'),
        requirement: UpdateRequirement.optional,
        triggeringVersion: AppVersion.parse('1.1.0'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: VersionPolicyGate.result(
            result: result,
            onUpdate: (_) {},
            optionalBuilder: (context, r, dismiss) => AlertDialog(
              title: Text('Custom ${r.latestVersion}'),
              actions: [
                TextButton(onPressed: dismiss, child: const Text('Close')),
              ],
            ),
            child: const Text('Home'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Custom 1.1.0'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Custom 1.1.0'), findsNothing);
    });

    testWidgets('wraps custom requiredBuilder in PopScope(canPop: false)', (
      tester,
    ) async {
      final result = UpdateResult(
        currentVersion: AppVersion.parse('1.0.0'),
        latestVersion: AppVersion.parse('2.0.0'),
        requirement: UpdateRequirement.required,
        triggeringVersion: AppVersion.parse('2.0.0'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: VersionPolicyGate.result(
            result: result,
            onUpdate: (_) {},
            requiredBuilder: (context, r) =>
                AlertDialog(title: Text('Blocked until ${r.latestVersion}')),
            child: const Text('Home'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Blocked until 2.0.0'), findsOneWidget);
      final popScope = tester.widget<PopScope>(find.byType(PopScope));
      expect(popScope.canPop, isFalse);
    });

    testWidgets('async evaluate shows loadingBuilder and then dialog', (
      tester,
    ) async {
      final completer = Completer<UpdateResult>();
      final result = UpdateResult(
        currentVersion: AppVersion.parse('1.0.0'),
        latestVersion: AppVersion.parse('1.1.0'),
        requirement: UpdateRequirement.optional,
        triggeringVersion: AppVersion.parse('1.1.0'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: VersionPolicyGate(
            evaluate: () => completer.future,
            onUpdate: (_) {},
            loadingBuilder: (_) => const Text('Loading...'),
            child: const Text('Home'),
          ),
        ),
      );

      expect(find.text('Loading...'), findsOneWidget);
      expect(find.text('Home'), findsNothing);

      completer.complete(result);
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Update available'), findsOneWidget);
    });

    testWidgets('async evaluate fails open on error and invokes onError', (
      tester,
    ) async {
      Object? capturedError;

      await tester.pumpWidget(
        MaterialApp(
          home: VersionPolicyGate(
            evaluate: () async => throw StateError('network error'),
            onUpdate: (_) {},
            onError: (error, _) => capturedError = error,
            child: const Text('Home'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(capturedError, isA<StateError>());
      expect(find.text('Home'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });
}
