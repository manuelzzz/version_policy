/// Flutter presentation layer for `version_policy`, providing ready-to-use
/// optional and required update dialogs, customizable builders, and
/// `l10n`-friendly copy configuration.
library;

export 'src/update_dialog.dart' show UpdateDialog, UpdateDialogStyle;
export 'src/update_prompt_store.dart'
    show InMemoryUpdatePromptStore, UpdatePromptStore;
export 'src/version_policy_gate.dart'
    show
        OptionalUpdateBuilder,
        RequiredUpdateBuilder,
        UpdateEvaluator,
        VersionPolicyErrorCallback,
        VersionPolicyGate;
export 'src/version_policy_strings.dart'
    show UpdateMessageBuilder, VersionPolicyStrings;
