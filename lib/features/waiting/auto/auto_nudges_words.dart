import '../../../core/config/app_config.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'auto_nudges.dart';

/// The words of one event's automatic nudges.
extension AutoNudgesWords on AppLocalizations {
  /// The Automatic nudges row's line: "Off. Rounds can ask for you."
  /// (V2NudgeWho), or once something is on, what and how often: "On.
  /// Answers and payments, every 2 days at most." (V2NudgeAuto).
  String autoNudgesLine(AutoNudges nudges) {
    if (!nudges.isOn) return autoNudgesOff(AppConfig.appName);
    final asks = [
      if (nudges.answers) 'a',
      if (nudges.payments) 'p',
      if (nudges.bring) 'b',
    ].join();
    return autoNudgesOn(
      autoNudgesWhat(asks),
      autoNudgesPaceWords('${nudges.pace.days}'),
    );
  }

  /// A pace's name in the sheet: "Every 2 days".
  String autoNudgesPaceName(AutoNudgePace pace) => switch (pace) {
    AutoNudgePace.daily => autoNudgesDaily,
    AutoNudgePace.everyTwoDays => autoNudgesEveryTwoDays,
    AutoNudgePace.weekly => autoNudgesWeekly,
  };

  /// The line under a pace in the sheet: "A gentler pace".
  String autoNudgesPaceNote(AutoNudgePace pace) => switch (pace) {
    AutoNudgePace.daily => autoNudgesDailyNote(AppConfig.appName),
    AutoNudgePace.everyTwoDays => autoNudgesEveryTwoDaysNote,
    AutoNudgePace.weekly => autoNudgesWeeklyNote,
  };
}
