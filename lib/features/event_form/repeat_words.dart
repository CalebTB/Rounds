import '../../core/clock/calendar_day.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/event_repeat.dart';

/// The six Repeats tiles (MvpCreateRepeats), in the order they sit, two per
/// row.
enum RepeatPick {
  never,
  weekly,
  fortnightly,
  monthly,
  yearly,
  custom;

  /// The repeat a tile stands for; null for Never and for Custom, whose
  /// repeat is its own.
  EventRepeat? get preset => switch (this) {
    RepeatPick.weekly => EventRepeat.weekly,
    RepeatPick.fortnightly => EventRepeat.fortnightly,
    RepeatPick.monthly => EventRepeat.monthly,
    RepeatPick.yearly => EventRepeat.yearly,
    RepeatPick.never || RepeatPick.custom => null,
  };

  /// The tile [repeat] picks: its preset's, or Custom for any other.
  static RepeatPick of(EventRepeat? repeat) {
    if (repeat == null) return RepeatPick.never;
    for (final pick in values) {
      if (pick.preset == repeat) return pick;
    }
    return RepeatPick.custom;
  }
}

/// The units Custom's switch offers: Days, Weeks, Months
/// (MvpCreateRepeatsCustom). Every year is a tile of its own.
const customRepeatUnits = [RepeatUnit.day, RepeatUnit.week, RepeatUnit.month];

/// Which of its month's weekdays [day] is: 1 for the first Thursday, up to
/// 5 for a fifth.
int weekdayOfMonth(CalendarDay day) => (day.day - 1) ~/ 7 + 1;

/// How the words for Repeats read, from the strings file.
extension RepeatWords on AppLocalizations {
  /// The Repeats row's value: "Never", "Every week", "Every 3 weeks"
  /// (MvpCreateRepeats, MvpCreateRepeatsCustom).
  String repeatValue(EventRepeat? repeat) => switch (repeat) {
    null => eventRepeatNever,
    EventRepeat(:final unit, :final every) => switch (unit) {
      RepeatUnit.day => eventRepeatEveryDays(every),
      RepeatUnit.week => eventRepeatEveryWeeks(every),
      RepeatUnit.month => eventRepeatEveryMonths(every),
      RepeatUnit.year => eventRepeatEveryYears(every),
    },
  };

  /// A tile's title: "Never", "Every week" and the rest.
  String repeatTileTitle(RepeatPick pick) => switch (pick) {
    RepeatPick.never => eventRepeatNever,
    RepeatPick.weekly => eventRepeatWeekly,
    RepeatPick.fortnightly => eventRepeatFortnightly,
    RepeatPick.monthly => eventRepeatMonthly,
    RepeatPick.yearly => eventRepeatYearly,
    RepeatPick.custom => eventRepeatCustom,
  };

  /// A tile's second line, worked out from the event's [day] in the
  /// phone's region: "On Thursdays", "Every other Thursday", "First
  /// Thursday" (a fifth Thursday is "Last Thursday", as the server repeats
  /// it), "On Dec 3". With no day yet, words that need none ("Same day
  /// each week"). Custom reads "Set your own" until it is picked, then its
  /// own repeat, [custom] ("Every 3 weeks").
  String repeatTileNote(
    RepeatPick pick, {
    required CalendarDay? day,
    EventRepeat? custom,
  }) {
    // Midnight UTC on the day: intl reads its fields, and nothing is
    // turned into local time.
    final fields = day?.toDateTime();
    return switch (pick) {
      RepeatPick.never => eventRepeatNeverNote,
      RepeatPick.weekly =>
        fields == null
            ? eventRepeatWeeklyNoDay
            : eventRepeatWeeklyNote('${fields.weekday}'),
      RepeatPick.fortnightly =>
        fields == null
            ? eventRepeatFortnightlyNoDay
            : eventRepeatFortnightlyNote(fields),
      RepeatPick.monthly =>
        fields == null
            ? eventRepeatMonthlyNoDay
            : eventRepeatMonthlyNote(_nth(weekdayOfMonth(day!)), fields),
      RepeatPick.yearly =>
        fields == null ? eventRepeatYearlyNoDay : eventRepeatYearlyNote(fields),
      RepeatPick.custom =>
        custom == null ? eventRepeatCustomNote : repeatValue(custom),
    };
  }

  /// The custom switch's word for [unit].
  String repeatUnitWord(RepeatUnit unit) => switch (unit) {
    RepeatUnit.day => eventRepeatDays,
    RepeatUnit.week => eventRepeatWeeks,
    RepeatUnit.month => eventRepeatMonths,
    // Not on the switch: Every year is its own tile.
    RepeatUnit.year => eventRepeatYearly,
  };

  /// The strings file's key for the nth weekday of a month; a fifth is the
  /// last.
  static String _nth(int nth) => switch (nth) {
    1 => 'first',
    2 => 'second',
    3 => 'third',
    4 => 'fourth',
    _ => 'last',
  };
}
