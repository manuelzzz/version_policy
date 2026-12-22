// Keep `package:flutter/cupertino.dart` and `package:flutter/material.dart`
// for compatibility across Flutter 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:version_policy/version_policy.dart';

import 'version_policy_strings.dart';

/// Visual style used by [UpdateDialog] and `VersionPolicyGate`.
enum UpdateDialogStyle {
  /// Renders a `CupertinoAlertDialog` on iOS and macOS, and a Material
  /// `AlertDialog` on all other platforms.
  adaptive,

  /// Always renders a Material `AlertDialog`.
  material,

  /// Always renders a Cupertino `CupertinoAlertDialog`.
  cupertino,
}

/// Default dialog rendered by `VersionPolicyGate` when an update is optional or
/// required.
class UpdateDialog extends StatelessWidget {
  /// Creates an [UpdateDialog] for [result].
  ///
  /// [onUpdate] is invoked when the user taps the primary update button.
  /// [onDismiss] is invoked when the user dismisses an optional update; if
  /// omitted, tapping the dismiss button pops the current route.
  ///
  /// Defaults [style] to [UpdateDialogStyle.adaptive].
  const UpdateDialog({
    super.key,
    required this.result,
    required this.onUpdate,
    this.onDismiss,
    this.strings = const VersionPolicyStrings(),
    this.style = UpdateDialogStyle.adaptive,
  });

  /// The evaluated update result to display.
  final UpdateResult result;

  /// Called when the user taps the primary update action.
  final VoidCallback onUpdate;

  /// Called when the user taps the dismiss action on an optional update.
  final VoidCallback? onDismiss;

  /// Copy configuration for the dialog title, body, and buttons.
  final VersionPolicyStrings strings;

  /// Visual style used when rendering this dialog.
  final UpdateDialogStyle style;

  bool _useCupertino(BuildContext context) {
    return switch (style) {
      UpdateDialogStyle.cupertino => true,
      UpdateDialogStyle.material => false,
      UpdateDialogStyle.adaptive => switch (Theme.of(context).platform) {
        TargetPlatform.iOS || TargetPlatform.macOS => true,
        _ => false,
      },
    };
  }

  @override
  Widget build(BuildContext context) {
    final isRequired = result.requirement == UpdateRequirement.required;
    final title = isRequired ? strings.requiredTitle : strings.optionalTitle;
    final message = isRequired
        ? strings.requiredMessage(result)
        : strings.optionalMessage(result);
    final dismissAction = onDismiss ?? () => Navigator.of(context).pop();

    if (_useCupertino(context)) {
      return CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          if (!isRequired)
            CupertinoDialogAction(
              onPressed: dismissAction,
              child: Text(strings.laterButtonLabel),
            ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: onUpdate,
            child: Text(strings.updateButtonLabel),
          ),
        ],
      );
    }

    return AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        if (!isRequired)
          TextButton(
            onPressed: dismissAction,
            child: Text(strings.laterButtonLabel),
          ),
        FilledButton(
          onPressed: onUpdate,
          child: Text(strings.updateButtonLabel),
        ),
      ],
    );
  }
}
