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

/// How a toast comes in. It leaves the same way, in `durationFast`.
enum AppToastEntrance {
  /// Up from 1.4 times its own height below, on `easeGlide` in
  /// `durationBase` (Motion 12 · Hide + undo). Every toast but one.
  glide,

  /// Up `space-4` on `easeSettle` in `durationBase`, in from clear over the
  /// first `durationFast`: Motion 23's "You're in" (decision 18).
  settle,
}

/// What a toast says, and its one action.
@immutable
class AppToastMessage {
  /// One short sentence, no full stop when it is a fragment.
  ///
  /// It comes in on Glide, as every toast does (Motion 12), unless a
  /// board draws another [entrance], as Motion 23 draws "You're in"
  /// (decision 18).
  const AppToastMessage.confirm(
    this.message, {
    this.entrance = AppToastEntrance.glide,
  }) : kind = AppToastKind.confirm,
       onAction = null;

  /// For something hidden or removed by a swipe, in place of "Are you
  /// sure?".
  const AppToastMessage.undo(this.message, {required VoidCallback onUndo})
    : kind = AppToastKind.undo,
      onAction = onUndo,
      entrance = AppToastEntrance.glide;

  /// For an action that failed. Put the control back as it was.
  const AppToastMessage.problem(this.message, {required VoidCallback onRetry})
    : kind = AppToastKind.problem,
      onAction = onRetry,
      entrance = AppToastEntrance.glide;

  final AppToastKind kind;
  final String message;
  final VoidCallback? onAction;

  /// How it comes in and leaves.
  final AppToastEntrance entrance;

  /// How long it stays by itself; null when it stays until dismissed.
  Duration? get lifetime => switch (kind) {
    AppToastKind.confirm => const Duration(seconds: ToastTiming.confirmSeconds),
    AppToastKind.undo => const Duration(seconds: ToastTiming.actionSeconds),
    AppToastKind.problem => null,
  };
}
