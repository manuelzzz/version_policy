// Keep `package:flutter/material.dart` for compatibility across Flutter 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:version_policy/version_policy.dart';

import 'version_policy_strings.dart';

/// Default Material dialog rendered by `VersionPolicyGate` when an update is
/// optional or required.
class UpdateDialog extends StatelessWidget {
  /// Creates an [UpdateDialog] for [result].
  ///
  /// [onUpdate] is invoked when the user taps the primary update button.
  /// [onDismiss] is invoked when the user dismisses an optional update; if
  /// omitted, tapping the dismiss button pops the current route.
  const UpdateDialog({
    super.key,
    required this.result,
    required this.onUpdate,
    this.onDismiss,
    this.strings = const VersionPolicyStrings(),
  });

  /// The evaluated update result to display.
  final UpdateResult result;

  /// Called when the user taps the primary update action.
  final VoidCallback onUpdate;

  /// Called when the user taps the dismiss action on an optional update.
  final VoidCallback? onDismiss;

  /// Copy configuration for the dialog title, body, and buttons.
  final VersionPolicyStrings strings;

  @override
  Widget build(BuildContext context) {
    final isRequired = result.requirement == UpdateRequirement.required;
    final title = isRequired ? strings.requiredTitle : strings.optionalTitle;
    final message = isRequired
        ? strings.requiredMessage(result)
        : strings.optionalMessage(result);

    return AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        if (!isRequired)
          TextButton(
            onPressed: onDismiss ?? () => Navigator.of(context).pop(),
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
