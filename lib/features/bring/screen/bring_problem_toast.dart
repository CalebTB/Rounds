import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/bring_failure.dart';

/// Says why a change to the bring list didn't happen, as a toast.
///
/// A change that couldn't reach the server, or that it turned away, gets
/// the problem toast with Retry, which runs [retry]. Anything else is the
/// list having moved on, which the screen already shows, and trying again
/// can't help: that is said once, with nothing to tap, as Secret Santa
/// says a draw that got there first. [takenBy] names the friend who claimed
/// the thing first, when known.
void sayBringProblem(
  ToastController? toasts,
  AppLocalizations strings,
  BringProblem problem, {
  required VoidCallback retry,
  String? takenBy,
}) {
  final said = switch (problem) {
    BringProblem.taken =>
      takenBy == null
          ? strings.bringTakenBySomeone
          : strings.bringTakenBy(takenBy),
    BringProblem.alreadyClaimed => strings.bringAlreadyClaimed,
    BringProblem.off => strings.bringOff,
    BringProblem.cancelled => strings.bringCancelled,
    BringProblem.notFound => strings.bringGone,
    BringProblem.notYours => strings.bringNotYours,
    BringProblem.tooMany => strings.bringFull,
    BringProblem.badLabel => strings.bringBadLabel,
    BringProblem.refused || BringProblem.unreachable => null,
  };
  toasts?.show(
    said == null
        ? AppToastMessage.problem(strings.bringCouldntSave, onRetry: retry)
        : AppToastMessage.confirm(said),
  );
}
