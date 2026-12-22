import 'dart:async';

// Keep `package:flutter/cupertino.dart` and `package:flutter/material.dart`
// for compatibility across Flutter 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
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

    testWidgets(
      'promptStore suppresses dismissed optional update and prompts for newer version',
      (tester) async {
        final store = InMemoryUpdatePromptStore();
        final v11Result = UpdateResult(
          currentVersion: AppVersion.parse('1.0.0'),
          latestVersion: AppVersion.parse('1.1.0'),
          requirement: UpdateRequirement.optional,
          triggeringVersion: AppVersion.parse('1.1.0'),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: VersionPolicyGate.result(
              result: v11Result,
              promptStore: store,
              onUpdate: (_) {},
              child: const Text('Home'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Update available'), findsOneWidget);
        await tester.tap(find.text('Later'));
        await tester.pumpAndSettle();

        expect(store.isSuppressed(AppVersion.parse('1.1.0')), isTrue);

        // Mounting a new gate with the same store suppresses 1.1.0.
        await tester.pumpWidget(
          MaterialApp(
            home: VersionPolicyGate.result(
              key: const ValueKey('second-gate'),
              result: v11Result,
              promptStore: store,
              onUpdate: (_) {},
              child: const Text('Home'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);

        // A newer optional release (1.2.0) is still shown.
        final v12Result = UpdateResult(
          currentVersion: AppVersion.parse('1.0.0'),
          latestVersion: AppVersion.parse('1.2.0'),
          requirement: UpdateRequirement.optional,
          triggeringVersion: AppVersion.parse('1.2.0'),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: VersionPolicyGate.result(
              key: const ValueKey('third-gate'),
              result: v12Result,
              promptStore: store,
              onUpdate: (_) {},
              child: const Text('Home'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Update available'), findsOneWidget);
      },
    );

    testWidgets('promptStore never suppresses required updates', (
      tester,
    ) async {
      final store = InMemoryUpdatePromptStore()
        ..recordDismissal(AppVersion.parse('1.2.0'));
      final requiredResult = UpdateResult(
        currentVersion: AppVersion.parse('1.0.0'),
        latestVersion: AppVersion.parse('1.2.0'),
        requirement: UpdateRequirement.required,
        triggeringVersion: AppVersion.parse('1.2.0'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: VersionPolicyGate.result(
            result: requiredResult,
            promptStore: store,
            onUpdate: (_) {},
            child: const Text('Home'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Update required'), findsOneWidget);
    });

    testWidgets('recheckOnResume re-evaluates on AppLifecycleState.resumed', (
      tester,
    ) async {
      var calls = 0;
      final noneResult = UpdateResult(
        currentVersion: AppVersion.parse('1.0.0'),
        latestVersion: AppVersion.parse('1.0.0'),
        requirement: UpdateRequirement.none,
        triggeringVersion: null,
      );
      final requiredResult = UpdateResult(
        currentVersion: AppVersion.parse('1.0.0'),
        latestVersion: AppVersion.parse('1.2.0'),
        requirement: UpdateRequirement.required,
        triggeringVersion: AppVersion.parse('1.2.0'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: VersionPolicyGate(
            recheckOnResume: true,
            evaluate: () async {
              calls++;
              return calls == 1 ? noneResult : requiredResult;
            },
            onUpdate: (_) {},
            child: const Text('Home'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(calls, 1);
      expect(find.byType(AlertDialog), findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('Update required'), findsOneWidget);

      // Resuming again while dialog is already open does not re-evaluate.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(calls, 2);
    });

    testWidgets('recheckOnResume false does not re-evaluate on resume', (
      tester,
    ) async {
      var calls = 0;
      final noneResult = UpdateResult(
        currentVersion: AppVersion.parse('1.0.0'),
        latestVersion: AppVersion.parse('1.0.0'),
        requirement: UpdateRequirement.none,
        triggeringVersion: null,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: VersionPolicyGate(
            evaluate: () async {
              calls++;
              return noneResult;
            },
            onUpdate: (_) {},
            child: const Text('Home'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(calls, 1);
    });

    testWidgets('minRecheckInterval throttles rapid resume evaluations', (
      tester,
    ) async {
      var calls = 0;
      final noneResult = UpdateResult(
        currentVersion: AppVersion.parse('1.0.0'),
        latestVersion: AppVersion.parse('1.0.0'),
        requirement: UpdateRequirement.none,
        triggeringVersion: null,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: VersionPolicyGate(
            recheckOnResume: true,
            minRecheckInterval: const Duration(minutes: 10),
            evaluate: () async {
              calls++;
              return noneResult;
            },
            onUpdate: (_) {},
            child: const Text('Home'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(calls, 1);
    });

    testWidgets(
      'dialogStyle cupertino renders CupertinoAlertDialog with PopScope(canPop: false)',
      (tester) async {
        final requiredResult = UpdateResult(
          currentVersion: AppVersion.parse('1.0.0'),
          latestVersion: AppVersion.parse('1.2.0'),
          requirement: UpdateRequirement.required,
          triggeringVersion: AppVersion.parse('1.2.0'),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: VersionPolicyGate.result(
              result: requiredResult,
              dialogStyle: UpdateDialogStyle.cupertino,
              onUpdate: (_) {},
              child: const Text('Home'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(CupertinoAlertDialog), findsOneWidget);
        final popScope = tester.widget<PopScope>(find.byType(PopScope));
        expect(popScope.canPop, isFalse);
      },
    );
  });
}
