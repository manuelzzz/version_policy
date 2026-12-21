// Keep `package:flutter/material.dart` for compatibility across Flutter 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:version_policy/version_policy.dart';
import 'package:version_policy_flutter/version_policy_flutter.dart';

void main() {
  runApp(const VersionPolicyFlutterExampleApp());
}

/// Example app demonstrating [VersionPolicyGate] with [VersionPolicyEngine].
class VersionPolicyFlutterExampleApp extends StatelessWidget {
  /// Creates the example application.
  const VersionPolicyFlutterExampleApp({super.key});

  Future<UpdateResult> _evaluatePolicy() async {
    final engine = VersionPolicyEngine(
      releases: [
        Release(
          version: AppVersion.parse('1.1.0'),
          policy: UpdatePolicy.optional,
        ),
        Release(
          version: AppVersion.parse('1.2.0'),
          policy: UpdatePolicy.required,
        ),
        Release(
          version: AppVersion.parse('1.3.0'),
          policy: UpdatePolicy.optional,
        ),
      ],
    );

    return engine.evaluate(currentVersion: AppVersion.parse('1.0.0'));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'version_policy_flutter Example',
      home: VersionPolicyGate(
        evaluate: _evaluatePolicy,
        onUpdate: (result) {
          debugPrint('Redirect user to update to ${result.latestVersion}');
        },
        child: const Scaffold(body: Center(child: Text('Application Home'))),
      ),
    );
  }
}
