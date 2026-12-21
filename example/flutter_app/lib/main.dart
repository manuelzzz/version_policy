// Keep `package:flutter/material.dart` for compatibility across Flutter 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:version_policy/version_policy.dart';

void main() {
  runApp(const VersionPolicyExampleApp());
}

/// Standalone Flutter example using `version_policy` client-side
/// (without VersionGate).
class VersionPolicyExampleApp extends StatelessWidget {
  const VersionPolicyExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'version_policy Flutter Example',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // In a real app, this comes from PackageInfo + Remote Config / static JSON.
  String _currentVersion = '1.0.0';
  UpdateResult? _lastResult;

  // Example release catalog evaluated locally by VersionPolicyEngine.
  static final _engine = VersionPolicyEngine(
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

  void _checkUpdate() {
    final result = _engine.evaluate(
      currentVersion: AppVersion.parse(_currentVersion),
    );
    setState(() => _lastResult = result);

    switch (result.requirement) {
      case UpdateRequirement.none:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You are on the latest version.')),
        );
      case UpdateRequirement.optional:
        _showUpdateDialog(
          title: 'Update available',
          message:
              'Version ${result.latestVersion} is available. '
              'You can update now or continue using $_currentVersion.',
          requiredUpdate: false,
        );
      case UpdateRequirement.required:
        _showUpdateDialog(
          title: 'Update required',
          message:
              'Version ${result.triggeringVersion} introduced a required '
              'update. Please update to ${result.latestVersion} to continue.',
          requiredUpdate: true,
        );
    }
  }

  Future<void> _showUpdateDialog({
    required String title,
    required String message,
    required bool requiredUpdate,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: !requiredUpdate,
      builder: (context) => PopScope(
        canPop: !requiredUpdate,
        child: AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            if (!requiredUpdate)
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Later'),
              ),
            FilledButton(
              onPressed: () {
                // Open the App Store / Play Store listing here.
                if (!requiredUpdate) {
                  Navigator.of(context).pop();
                }
              },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('version_policy (Client-Side)')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Simulated installed version:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: '1.0.0', label: Text('1.0.0 (required)')),
                ButtonSegment(value: '1.2.0', label: Text('1.2.0 (optional)')),
                ButtonSegment(value: '1.3.0', label: Text('1.3.0 (none)')),
              ],
              selected: {_currentVersion},
              onSelectionChanged: (selection) {
                setState(() {
                  _currentVersion = selection.first;
                  _lastResult = null;
                });
              },
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _checkUpdate,
              child: const Text('Evaluate update policy'),
            ),
            if (_lastResult != null) ...[
              const SizedBox(height: 24),
              Text('Requirement: ${_lastResult!.requirement.name}'),
              Text('Latest version: ${_lastResult!.latestVersion}'),
              Text(
                'Triggering version: '
                '${_lastResult!.triggeringVersion ?? 'none'}',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
