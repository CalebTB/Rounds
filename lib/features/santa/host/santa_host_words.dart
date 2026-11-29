import '../../../l10n/generated/app_localizations.dart';
import '../data/santa_failure.dart';

/// What host setup does with a problem: say it in a toast, or, for a
/// refused gift limit, under the field.
enum SantaHostChange { giftLimit, addPair, removePair, draw }

/// The toast for a change to setup that didn't save, by its [problem].
///
/// Names drawn meanwhile, the Secret Santa switched off or gone, or
/// someone no longer in the group each have their own words; anything
/// else, no connection included, is the change's own "Couldn't …".
String santaHostProblemWords(
  AppLocalizations strings,
  SantaHostChange change,
  SantaProblem problem,
) => switch (problem) {
  SantaProblem.alreadyDrawn => strings.santaHostAlreadyDrawn,
  SantaProblem.off ||
  SantaProblem.notFound ||
  SantaProblem.refused => strings.santaHostSetupGone,
  SantaProblem.notInGroup => strings.santaHostNotInGroup,
  SantaProblem.tooFew => strings.santaHostDrawTooFew,
  SantaProblem.impossible => strings.santaHostPairsImpossible,
  SantaProblem.badField || SantaProblem.unreachable => switch (change) {
    SantaHostChange.giftLimit => strings.santaHostGiftLimitFailed,
    SantaHostChange.addPair => strings.santaHostAddPairFailed,
    SantaHostChange.removePair => strings.santaHostRemovePairFailed,
    SantaHostChange.draw => strings.santaHostDrawFailed,
  },
};

/// Whether trying [problem] again could help: no connection, or a value
/// the server refused. Otherwise the Secret Santa on screen is out of
/// date, and the toast's Retry reads it again instead.
bool santaHostCanRetry(SantaProblem problem) =>
    problem == SantaProblem.unreachable || problem == SantaProblem.badField;
