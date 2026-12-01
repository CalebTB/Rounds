import '../../l10n/generated/app_localizations.dart';
import 'nudge_failure.dart';

/// How a nudge that didn't go is worded, from the strings file.
extension NudgeWords on AppLocalizations {
  /// The toast for [problem], nudging [name].
  ///
  /// Already nudged today and nothing to nudge about are no trouble: the
  /// person is nudged, or has answered. The event cancelled or names drawn
  /// meanwhile have their own words; anything else the server refused is
  /// "something changed", and no connection is "Couldn't nudge".
  String nudgeProblemWords(NudgeProblem problem, String name) =>
      switch (problem) {
        NudgeProblem.tooSoon => nudgeTooSoon(name),
        NudgeProblem.nothingToNudge => nudgeAnswered(name),
        NudgeProblem.cancelled => nudgeCancelled(name),
        NudgeProblem.alreadyDrawn => nudgeDrawn(name),
        NudgeProblem.notFound ||
        NudgeProblem.off ||
        NudgeProblem.refused => nudgeOutOfDate(name),
        NudgeProblem.unreachable => nudgeFailed(name),
      };
}
