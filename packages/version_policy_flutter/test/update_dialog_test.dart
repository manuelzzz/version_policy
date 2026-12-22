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
  group('UpdateDialog', () {
    testWidgets('renders optional dialog with Later and Update actions', (
      tester,
    ) async {
      var updated = false;
      var dismissed = false;
      final result = UpdateResult(
        currentVersion: AppVersion.parse('1.0.0'),
        latestVersion: AppVersion.parse('1.2.0'),
        requirement: UpdateRequirement.optional,
        triggeringVersion: AppVersion.parse('1.2.0'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdateDialog(
              result: result,
              onUpdate: () => updated = true,
              onDismiss: () => dismissed = true,
            ),
          ),
        ),
      );

      expect(find.text('Update available'), findsOneWidget);
      expect(find.textContaining('1.2.0'), findsOneWidget);
      expect(find.text('Later'), findsOneWidget);
      expect(find.text('Update'), findsOneWidget);

      await tester.tap(find.text('Later'));
      expect(dismissed, isTrue);

      await tester.tap(find.text('Update'));
      expect(updated, isTrue);
    });

    testWidgets('renders required dialog without Later action', (tester) async {
      var updated = false;
      final result = UpdateResult(
        currentVersion: AppVersion.parse('1.0.0'),
        latestVersion: AppVersion.parse('1.4.0'),
        requirement: UpdateRequirement.required,
        triggeringVersion: AppVersion.parse('1.2.0'),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdateDialog(result: result, onUpdate: () => updated = true),
          ),
        ),
      );

      expect(find.text('Update required'), findsOneWidget);
      expect(find.textContaining('1.2.0'), findsOneWidget);
      expect(find.textContaining('1.4.0'), findsOneWidget);
      expect(find.text('Later'), findsNothing);
      expect(find.text('Update'), findsOneWidget);

      await tester.tap(find.text('Update'));
      expect(updated, isTrue);
    });

    testWidgets('uses custom VersionPolicyStrings', (tester) async {
      final result = UpdateResult(
        currentVersion: AppVersion.parse('1.0.0'),
        latestVersion: AppVersion.parse('1.1.0'),
        requirement: UpdateRequirement.optional,
        triggeringVersion: AppVersion.parse('1.1.0'),
      );

      final strings = VersionPolicyStrings(
        optionalTitle: 'Nova versao',
        optionalMessageBuilder: (r) => 'Atualize para ${r.latestVersion}',
        updateButtonLabel: 'Atualizar',
        laterButtonLabel: 'Depois',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdateDialog(
              result: result,
              onUpdate: () {},
              strings: strings,
            ),
          ),
        ),
      );

      expect(find.text('Nova versao'), findsOneWidget);
      expect(find.text('Atualize para 1.1.0'), findsOneWidget);
      expect(find.text('Atualizar'), findsOneWidget);
      expect(find.text('Depois'), findsOneWidget);
    });

    testWidgets(
      'adaptive style renders CupertinoAlertDialog on iOS and macOS',
      (tester) async {
        final result = UpdateResult(
          currentVersion: AppVersion.parse('1.0.0'),
          latestVersion: AppVersion.parse('1.2.0'),
          requirement: UpdateRequirement.optional,
          triggeringVersion: AppVersion.parse('1.2.0'),
        );

        for (final platform in [TargetPlatform.iOS, TargetPlatform.macOS]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(platform: platform),
              home: Scaffold(
                body: UpdateDialog(result: result, onUpdate: () {}),
              ),
            ),
          );

          expect(find.byType(CupertinoAlertDialog), findsOneWidget);
          expect(find.byType(CupertinoDialogAction), findsNWidgets(2));
          expect(find.byType(AlertDialog), findsNothing);
        }
      },
    );

    testWidgets('adaptive style renders Material AlertDialog on Android', (
      tester,
    ) async {
      final result = UpdateResult(
        currentVersion: AppVersion.parse('1.0.0'),
        latestVersion: AppVersion.parse('1.2.0'),
        requirement: UpdateRequirement.optional,
        triggeringVersion: AppVersion.parse('1.2.0'),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.android),
          home: Scaffold(
            body: UpdateDialog(result: result, onUpdate: () {}),
          ),
        ),
      );

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(CupertinoAlertDialog), findsNothing);
    });

    testWidgets('explicit cupertino and material styles override platform', (
      tester,
    ) async {
      final result = UpdateResult(
        currentVersion: AppVersion.parse('1.0.0'),
        latestVersion: AppVersion.parse('1.2.0'),
        requirement: UpdateRequirement.required,
        triggeringVersion: AppVersion.parse('1.2.0'),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.android),
          home: Scaffold(
            body: UpdateDialog(
              result: result,
              style: UpdateDialogStyle.cupertino,
              onUpdate: () {},
            ),
          ),
        ),
      );

      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      expect(find.byType(CupertinoDialogAction), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: Scaffold(
            body: UpdateDialog(
              result: result,
              style: UpdateDialogStyle.material,
              onUpdate: () {},
            ),
          ),
        ),
      );

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(CupertinoAlertDialog), findsNothing);
    });
  });
}
