import 'package:flutter/foundation.dart';

import '../../theme/theme.dart';

/// The three kinds of toast (Toast README).
enum AppToastKind {
  /// A `mint` check and the message: "Invite link copied".
  confirm,

  /// The message and Undo, with the coral bar draining over the time left.
  undo,

  /// What went wrong and what state things are in now, with Retry.
  problem,
}

/// What a toast says, and its one action.
@immutable
class AppToastMessage {
  /// One short sentence, no full stop when it is a fragment.
  const AppToastMessage.confirm(this.message)
    : kind = AppToastKind.confirm,
      onAction = null;

  /// For something hidden or removed by a swipe, in place of "Are you
  /// sure?".
  const AppToastMessage.undo(this.message, {required VoidCallback onUndo})
    : kind = AppToastKind.undo,
      onAction = onUndo;

  /// For an action that failed. Put the control back as it was.
  const AppToastMessage.problem(this.message, {required VoidCallback onRetry})
    : kind = AppToastKind.problem,
      onAction = onRetry;

  final AppToastKind kind;
  final String message;
  final VoidCallback? onAction;

  /// How long it stays by itself; null when it stays until dismissed.
  Duration? get lifetime => switch (kind) {
    AppToastKind.confirm => const Duration(seconds: ToastTiming.confirmSeconds),
    AppToastKind.undo => const Duration(seconds: ToastTiming.actionSeconds),
    AppToastKind.problem => null,
  };
}
