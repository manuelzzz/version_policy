import 'package:version_policy/version_policy.dart';

/// Builds a localized dialog message for a given [UpdateResult].
typedef UpdateMessageBuilder = String Function(UpdateResult result);

/// Immutable, `l10n`-friendly copy configuration for [UpdateDialog] and
/// [VersionPolicyGate].
class VersionPolicyStrings {
  /// Creates a [VersionPolicyStrings] configuration with optional overrides.
  const VersionPolicyStrings({
    this.optionalTitle = 'Update available',
    this.requiredTitle = 'Update required',
    this.optionalMessageBuilder,
    this.requiredMessageBuilder,
    this.updateButtonLabel = 'Update',
    this.laterButtonLabel = 'Later',
  });

  /// Dialog title shown when [UpdateResult.requirement] is
  /// [UpdateRequirement.optional].
  final String optionalTitle;

  /// Dialog title shown when [UpdateResult.requirement] is
  /// [UpdateRequirement.required].
  final String requiredTitle;

  /// Custom message builder for [UpdateRequirement.optional] updates.
  ///
  /// When `null`, [optionalMessage] returns a default English message
  /// mentioning [UpdateResult.latestVersion] and [UpdateResult.currentVersion].
  final UpdateMessageBuilder? optionalMessageBuilder;

  /// Custom message builder for [UpdateRequirement.required] updates.
  ///
  /// When `null`, [requiredMessage] returns a default English message
  /// mentioning [UpdateResult.triggeringVersion] and
  /// [UpdateResult.latestVersion].
  final UpdateMessageBuilder? requiredMessageBuilder;

  /// Label for the primary update action button.
  final String updateButtonLabel;

  /// Label for the secondary dismiss button on optional update dialogs.
  final String laterButtonLabel;

  /// Returns the dialog body message for an [UpdateRequirement.optional]
  /// [result].
  String optionalMessage(UpdateResult result) {
    final builder = optionalMessageBuilder;
    if (builder != null) {
      return builder(result);
    }
    return 'Version ${result.latestVersion} is available. '
        'You can update now or continue using ${result.currentVersion}.';
  }

  /// Returns the dialog body message for an [UpdateRequirement.required]
  /// [result].
  String requiredMessage(UpdateResult result) {
    final builder = requiredMessageBuilder;
    if (builder != null) {
      return builder(result);
    }
    final blocker = result.triggeringVersion ?? result.latestVersion;
    return 'Version $blocker introduced a required update. '
        'Please update to ${result.latestVersion} to continue.';
  }
}
