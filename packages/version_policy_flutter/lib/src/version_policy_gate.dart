import 'dart:async';

// Keep `package:flutter/material.dart` for compatibility across Flutter 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:version_policy/version_policy.dart';

import 'update_dialog.dart';
import 'update_prompt_store.dart';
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
  ///
  /// Set [recheckOnResume] to `true` to re-run [evaluate] when the app returns
  /// to the foreground (`AppLifecycleState.resumed`), optionally throttled by
  /// [minRecheckInterval]. Provide [promptStore] to suppress repeated optional
  /// update prompts after dismissal.
  const VersionPolicyGate({
    super.key,
    required UpdateEvaluator this.evaluate,
    required this.onUpdate,
    required this.child,
    this.optionalBuilder,
    this.requiredBuilder,
    this.strings = const VersionPolicyStrings(),
    this.dialogStyle = UpdateDialogStyle.adaptive,
    this.loadingBuilder,
    this.onError,
    this.promptStore,
    this.recheckOnResume = false,
    this.minRecheckInterval,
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
    this.dialogStyle = UpdateDialogStyle.adaptive,
    this.promptStore,
  }) : evaluate = null,
       loadingBuilder = null,
       onError = null,
       recheckOnResume = false,
       minRecheckInterval = null;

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

  /// Visual style used by the default [UpdateDialog] (defaults to
  /// [UpdateDialogStyle.adaptive]).
  final UpdateDialogStyle dialogStyle;

  /// Optional widget rendered while an asynchronous [UpdateEvaluator] is
  /// running. When `null`, [child] is rendered immediately.
  final WidgetBuilder? loadingBuilder;

  /// Optional error callback invoked when an asynchronous [UpdateEvaluator]
  /// or [UpdatePromptStore] throws.
  final VersionPolicyErrorCallback? onError;

  /// Optional store used to persist dismissal / snooze state for
  /// [UpdateRequirement.optional] updates.
  ///
  /// Never suppresses [UpdateRequirement.required] updates.
  final UpdatePromptStore? promptStore;

  /// Whether to re-run [evaluate] when the app returns to
  /// [AppLifecycleState.resumed].
  ///
  /// Defaults to `false`. Ignored by [VersionPolicyGate.result].
  final bool recheckOnResume;

  /// Minimum time between consecutive evaluations triggered by
  /// [recheckOnResume].
  final Duration? minRecheckInterval;

  @override
  State<VersionPolicyGate> createState() => _VersionPolicyGateState();
}

class _VersionPolicyGateState extends State<VersionPolicyGate>
    with WidgetsBindingObserver {
  bool _isLoading = false;
  bool _isEvaluating = false;
  bool _isDialogOpen = false;
  bool _observingLifecycle = false;
  DateTime? _lastEvaluationTime;
  UpdateResult? _lastPresentedResult;

  @override
  void initState() {
    super.initState();
    _syncLifecycleObserver();
    final initialResult = widget.result;
    if (initialResult != null) {
      _schedulePresentation(initialResult);
    } else if (widget.evaluate != null) {
      _isLoading = true;
      unawaited(_runEvaluation(widget.evaluate!, isInitial: true));
    }
  }

  @override
  void didUpdateWidget(covariant VersionPolicyGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncLifecycleObserver();
    final nextResult = widget.result;
    if (nextResult != null && nextResult != oldWidget.result) {
      _schedulePresentation(nextResult);
    }
  }

  @override
  void dispose() {
    if (_observingLifecycle) {
      WidgetsBinding.instance.removeObserver(this);
      _observingLifecycle = false;
    }
    super.dispose();
  }

  void _syncLifecycleObserver() {
    final shouldObserve = widget.recheckOnResume && widget.evaluate != null;
    if (shouldObserve && !_observingLifecycle) {
      WidgetsBinding.instance.addObserver(this);
      _observingLifecycle = true;
    } else if (!shouldObserve && _observingLifecycle) {
      WidgetsBinding.instance.removeObserver(this);
      _observingLifecycle = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed ||
        !widget.recheckOnResume ||
        widget.evaluate == null ||
        _isEvaluating ||
        _isDialogOpen) {
      return;
    }

    final minInterval = widget.minRecheckInterval;
    final lastEval = _lastEvaluationTime;
    if (minInterval != null &&
        lastEval != null &&
        DateTime.now().difference(lastEval) < minInterval) {
      return;
    }

    unawaited(_runEvaluation(widget.evaluate!, isInitial: false));
  }

  Future<void> _runEvaluation(
    UpdateEvaluator evaluate, {
    required bool isInitial,
  }) async {
    _isEvaluating = true;
    _lastEvaluationTime = DateTime.now();
    try {
      final result = await evaluate();
      if (!mounted) {
        return;
      }
      if (isInitial) {
        setState(() => _isLoading = false);
      }
      _schedulePresentation(result, allowRepeat: !isInitial);
    } catch (error, stackTrace) {
      if (!mounted) {
        return;
      }
      if (isInitial) {
        setState(() => _isLoading = false);
      }
      widget.onError?.call(error, stackTrace);
    } finally {
      _isEvaluating = false;
    }
  }

  void _schedulePresentation(UpdateResult result, {bool allowRepeat = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_presentIfNeeded(result, allowRepeat: allowRepeat));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _presentIfNeeded(
    UpdateResult result, {
    bool allowRepeat = false,
  }) async {
    if (result.requirement == UpdateRequirement.none || _isDialogOpen) {
      return;
    }
    if (!allowRepeat && _lastPresentedResult == result) {
      return;
    }

    final isRequired = result.requirement == UpdateRequirement.required;
    final store = widget.promptStore;
    if (!isRequired && store != null) {
      var suppressed = false;
      try {
        suppressed = await store.isSuppressed(result.latestVersion);
      } catch (error, stackTrace) {
        widget.onError?.call(error, stackTrace);
      }
      if (!mounted || suppressed || _isDialogOpen) {
        return;
      }
    }

    _lastPresentedResult = result;
    _isDialogOpen = true;

    try {
      await showDialog<void>(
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
                  style: widget.dialogStyle,
                  onUpdate: () => widget.onUpdate(result),
                );
          } else {
            dialogContent =
                widget.optionalBuilder?.call(dialogContext, result, dismiss) ??
                UpdateDialog(
                  result: result,
                  strings: widget.strings,
                  style: widget.dialogStyle,
                  onUpdate: () => widget.onUpdate(result),
                  onDismiss: dismiss,
                );
          }

          return PopScope(canPop: !isRequired, child: dialogContent);
        },
      );
    } finally {
      _isDialogOpen = false;
    }

    if (!isRequired && store != null) {
      try {
        await store.recordDismissal(result.latestVersion);
      } catch (error, stackTrace) {
        widget.onError?.call(error, stackTrace);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && widget.loadingBuilder != null) {
      return widget.loadingBuilder!(context);
    }
    return widget.child;
  }
}
