// Repeats' words (MvpCreateRepeats, MvpCreateRepeatsCustom): each tile's
// second line from the event's day, and the Repeats row's value.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/event_form/repeat_words.dart';
import 'package:rounds/features/events/event_repeat.dart';
import 'package:rounds/l10n/generated/app_localizations_en.dart';

import '../../support/app_harness.dart';

/// Thursday, Dec 3, 2026: the boards' day.
const _dec3 = CalendarDay(2026, 12, 3);

void main() {
  setUpAll(initializeDateFormatting);

  group('a tile\'s second line, from the event\'s day', () {
    String note(RepeatPick pick, CalendarDay? day) =>
        strings.repeatTileNote(pick, day: day);

    test('reads as the board does for Thursday, Dec 3', () {
      expect(note(RepeatPick.never, _dec3), 'Just this once');
      expect(note(RepeatPick.weekly, _dec3), 'On Thursdays');
      expect(note(RepeatPick.fortnightly, _dec3), 'Every other Thursday');
      expect(note(RepeatPick.monthly, _dec3), 'First Thursday');
      expect(note(RepeatPick.yearly, _dec3), 'On Dec 3');
      expect(note(RepeatPick.custom, _dec3), 'Set your own');
    });

    test('Every month names which of the month\'s weekdays it is, and a '
        'fifth is the last, as the server repeats it', () {
      expect(
        [
          for (final day in [3, 10, 17, 24, 31])
            note(RepeatPick.monthly, CalendarDay(2026, 12, day)),
        ],
        [
          'First Thursday',
          'Second Thursday',
          'Third Thursday',
          'Fourth Thursday',
          'Last Thursday',
        ],
      );
      // The 29th of a month is always its fifth weekday of that name.
      expect(
        note(RepeatPick.monthly, const CalendarDay(2026, 11, 29)),
        'Last Sunday',
      );
      expect(weekdayOfMonth(const CalendarDay(2026, 11, 28)), 4);
    });

    test('follows the day as it changes', () {
      const saturday = CalendarDay(2026, 12, 12);
      expect(note(RepeatPick.weekly, saturday), 'On Saturdays');
      expect(note(RepeatPick.fortnightly, saturday), 'Every other Saturday');
      expect(note(RepeatPick.monthly, saturday), 'Second Saturday');
      expect(note(RepeatPick.yearly, saturday), 'On Dec 12');
      for (final (weekday, words) in [
        (const CalendarDay(2026, 11, 30), 'On Mondays'),
        (const CalendarDay(2026, 12, 1), 'On Tuesdays'),
        (const CalendarDay(2026, 12, 2), 'On Wednesdays'),
        (const CalendarDay(2026, 12, 4), 'On Fridays'),
        (const CalendarDay(2026, 12, 6), 'On Sundays'),
      ]) {
        expect(note(RepeatPick.weekly, weekday), words);
      }
    });

    test('the date follows the phone\'s region', () {
      final uk = AppLocalizationsEn('en_GB');
      expect(uk.repeatTileNote(RepeatPick.yearly, day: _dec3), 'On 3 Dec');
    });

    test('with no day yet, words that need none', () {
      expect(note(RepeatPick.never, null), 'Just this once');
      expect(note(RepeatPick.weekly, null), 'Same day each week');
      expect(note(RepeatPick.fortnightly, null), 'Every other week');
      expect(note(RepeatPick.monthly, null), 'Once a month');
      expect(note(RepeatPick.yearly, null), 'Once a year');
      expect(note(RepeatPick.custom, null), 'Set your own');
    });

    test('Custom, once picked, reads its own repeat', () {
      expect(
        strings.repeatTileNote(
          RepeatPick.custom,
          day: _dec3,
          custom: const EventRepeat(RepeatUnit.week, 3),
        ),
        'Every 3 weeks',
      );
    });
  });

  test('the Repeats row reads the choice', () {
    expect(
      [
        for (final repeat in <EventRepeat?>[
          null,
          EventRepeat.weekly,
          EventRepeat.fortnightly,
          EventRepeat.monthly,
          EventRepeat.yearly,
          const EventRepeat(RepeatUnit.week, 3),
          const EventRepeat(RepeatUnit.day, 1),
          const EventRepeat(RepeatUnit.day, 4),
          const EventRepeat(RepeatUnit.month, 6),
        ])
          strings.repeatValue(repeat),
      ],
      [
        'Never',
        'Every week',
        'Every 2 weeks',
        'Every month',
        'Every year',
        'Every 3 weeks',
        'Every day',
        'Every 4 days',
        'Every 6 months',
      ],
    );
  });

  test('a repeat picks its preset\'s tile, or Custom', () {
    expect(RepeatPick.of(null), RepeatPick.never);
    expect(RepeatPick.of(EventRepeat.weekly), RepeatPick.weekly);
    expect(RepeatPick.of(EventRepeat.fortnightly), RepeatPick.fortnightly);
    expect(RepeatPick.of(EventRepeat.monthly), RepeatPick.monthly);
    expect(RepeatPick.of(EventRepeat.yearly), RepeatPick.yearly);
    expect(
      RepeatPick.of(const EventRepeat(RepeatUnit.week, 3)),
      RepeatPick.custom,
    );
    expect(
      RepeatPick.of(const EventRepeat(RepeatUnit.day, 1)),
      RepeatPick.custom,
    );
  });
}
