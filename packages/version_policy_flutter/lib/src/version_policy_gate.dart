import 'dart:async';

// Keep `package:flutter/material.dart` for compatibility across Flutter 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:version_policy/version_policy.dart';

import 'update_dialog.dart';
import 'version_policy_strings.dart';

/// Asynchronously evaluates the current application's update requirement.
typedef UpdateEvaluator = Future<UpdateResult> Function();

/// Builds a custom widget for an [UpdateRequirement.optional] prompt.
///
/// Invoke [dismiss] to close the presented dialog.
typedef OptionalUpdateBuilder = Widget Function(
  BuildContext context,
  UpdateResult result,
  VoidCallback dismiss,
);

/// Builds a custom widget for an [UpdateRequirement.required] prompt.
typedef RequiredUpdateBuilder = Widget Function(
  BuildContext context,
  UpdateResult result,
);

/// Called when an asynchronous [UpdateEvaluator] throws an error.
typedef VersionPolicyErrorCallback = void Function(
  Object error,
  StackTrace stackTrace,
);

/// Wraps [child] and presents an update prompt whenever the evaluated
/// [UpdateResult] indicates an optional or required update.
///
/// Use the default constructor to run an asynchronous [evaluate] callback on
/// mount (failing open by default if [evaluate] throws), or use
/// [VersionPolicyGate.result] when you already have an [UpdateResult].
class VersionPolicyGate extends StatefulWidget {
  /// Creates a [VersionPolicyGate] that runs [evaluate] when mounted.
  ///
  /// If [evaluate] throws, [onError] is invoked (if provided) and [child] is
  /// rendered without blocking the user (fail-open).
  const VersionPolicyGate({
    super.key,
    required UpdateEvaluator this.evaluate,
    required this.onUpdate,
    required this.child,
    this.optionalBuilder,
    this.requiredBuilder,
    this.strings = const VersionPolicyStrings(),
    this.loadingBuilder,
    this.onError,
  }) : result = null;

  /// Creates a [VersionPolicyGate] from a pre-computed [result].
  const VersionPolicyGate.result({
    super.key,
    required UpdateResult this.result,
    required this.onUpdate,
    required this.child,
    this.optionalBuilder,
    this.requiredBuilder,
    this.strings = const VersionPolicyStrings(),
  }) : evaluate = null,
       loadingBuilder = null,
       onError = null;

  /// Asynchronous callback invoked on mount to evaluate the update policy.
  final UpdateEvaluator? evaluate;

  /// Pre-computed update result evaluated outside this widget.
  final UpdateResult? result;

  /// Called when the user taps the primary update action in the default
  /// [UpdateDialog].
  final ValueChanged<UpdateResult> onUpdate;

  /// The application content wrapped by this gate.
  final Widget child;

  /// Optional custom dialog builder for [UpdateRequirement.optional].
  final OptionalUpdateBuilder? optionalBuilder;

  /// Optional custom dialog builder for [UpdateRequirement.required].
  ///
  /// The returned widget is automatically wrapped in `PopScope(canPop: false)`
  /// so system back navigation cannot bypass a required update.
  final RequiredUpdateBuilder? requiredBuilder;

  /// Copy configuration for the default [UpdateDialog].
  final VersionPolicyStrings strings;

  /// Optional widget rendered while an asynchronous [UpdateEvaluator] is
  /// running. When `null`, [child] is rendered immediately.
  final WidgetBuilder? loadingBuilder;

  /// Optional error callback invoked when an asynchronous [UpdateEvaluator]
  /// throws.
  final VersionPolicyErrorCallback? onError;

  @override
  State<VersionPolicyGate> createState() => _VersionPolicyGateState();
}

class _VersionPolicyGateState extends State<VersionPolicyGate> {
  bool _isLoading = false;
  UpdateResult? _lastPresentedResult;

  @override
  void initState() {
    super.initState();
    final initialResult = widget.result;
    if (initialResult != null) {
      _schedulePresentation(initialResult);
    } else if (widget.evaluate != null) {
      _isLoading = true;
      unawaited(_runEvaluation(widget.evaluate!));
    }
  }

  @override
  void didUpdateWidget(covariant VersionPolicyGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextResult = widget.result;
    if (nextResult != null && nextResult != oldWidget.result) {
      _schedulePresentation(nextResult);
    }
  }

  Future<void> _runEvaluation(UpdateEvaluator evaluate) async {
    try {
      final result = await evaluate();
      if (!mounted) {
        return;
      }
      setState(() => _isLoading = false);
      _schedulePresentation(result);
    } catch (error, stackTrace) {
      if (!mounted) {
        return;
      }
      setState(() => _isLoading = false);
      widget.onError?.call(error, stackTrace);
    }
  }

  void _schedulePresentation(UpdateResult result) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _presentIfNeeded(result);
    });
  }

  void _presentIfNeeded(UpdateResult result) {
    if (result.requirement == UpdateRequirement.none ||
        _lastPresentedResult == result) {
      return;
    }
    _lastPresentedResult = result;

    final isRequired = result.requirement == UpdateRequirement.required;
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: !isRequired,
        builder: (dialogContext) {
          void dismiss() => Navigator.of(dialogContext).pop();

          final Widget dialogContent;
          if (isRequired) {
            dialogContent =
                widget.requiredBuilder?.call(dialogContext, result) ??
                UpdateDialog(
                  result: result,
                  strings: widget.strings,
                  onUpdate: () => widget.onUpdate(result),
                );
          } else {
            dialogContent =
                widget.optionalBuilder?.call(dialogContext, result, dismiss) ??
                UpdateDialog(
                  result: result,
                  strings: widget.strings,
                  onUpdate: () => widget.onUpdate(result),
                  onDismiss: dismiss,
                );
          }

          return PopScope(canPop: !isRequired, child: dialogContent);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && widget.loadingBuilder != null) {
      return widget.loadingBuilder!(context);
    }
    return widget.child;
  }
}
