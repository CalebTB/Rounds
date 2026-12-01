// The date tile (DateTile README): its label rule, its tones, its two
// sizes, and how it holds at 1x, 2x and 3.1x on the small and the large
// phone.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/date_tile/date_tile_label.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart' show phoneTextScales;
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'harness.dart';

/// The boards' today: Thursday, Nov 26, 2026 (MvpHome's "in 19 days" to
/// Dec 15, MvpCrew's "in 44 days" to Jan 9).
const boardsToday = CalendarDay(2026, 11, 26);

/// Puts the test's phone in [locale] until the test ends.
void usePhoneLocale(WidgetTester tester, Locale locale) {
  tester.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
}

Widget tile(
  CalendarDay day, {
  CalendarDay today = boardsToday,
  DateTileState state = DateTileState.answered,
  DateTileSize size = DateTileSize.standard,
}) => Center(
  child: DateTile(day: day, today: today, state: state, size: size),
);

/// The tile's ground.
DecoratedBox groundOf(WidgetTester tester) => tester.widget<DecoratedBox>(
  find.descendant(
    of: find.byType(DateTile),
    matching: find.byType(DecoratedBox),
  ),
);

void main() {
  group('the label', () {
    setUpAll(initializeDateFormatting);

    String label(CalendarDay day, CalendarDay today, String locale) =>
        dateTileLabel(day: day, today: today, locale: locale);

    for (final locale in ['en_US', 'en_GB']) {
      test('in $locale: the weekday from today to seven days on, the month '
          'after', () {
        // Today, and the boards' Sat 28 and Thu 3.
        expect(label(boardsToday, boardsToday, locale), 'THU');
        expect(
          label(const CalendarDay(2026, 11, 28), boardsToday, locale),
          'SAT',
        );
        expect(
          label(const CalendarDay(2026, 12, 3), boardsToday, locale),
          'THU',
        );
        // Eight days on is the month: MvpPollGrid's Dec 4.
        expect(
          label(const CalendarDay(2026, 12, 4), boardsToday, locale),
          'DEC',
        );
        expect(
          label(const CalendarDay(2026, 12, 12), boardsToday, locale),
          'DEC',
        );
      });

      test('in $locale: across a month end and a year end', () {
        // Seven days on from Monday, Dec 28 is Monday, Jan 4 in another
        // month and year; the day after is January's.
        const today = CalendarDay(2026, 12, 28);
        expect(label(const CalendarDay(2026, 12, 31), today, locale), 'THU');
        expect(label(const CalendarDay(2027, 1, 1), today, locale), 'FRI');
        expect(label(const CalendarDay(2027, 1, 4), today, locale), 'MON');
        expect(label(const CalendarDay(2027, 1, 5), today, locale), 'JAN');
      });

      test('in $locale: a day before today reads its month', () {
        expect(
          label(const CalendarDay(2026, 11, 25), boardsToday, locale),
          'NOV',
        );
        expect(
          label(const CalendarDay(2026, 10, 30), boardsToday, locale),
          'OCT',
        );
      });
    }

    test('three letters even where the region\'s short month is longer', () {
      // The UK writes September short as "Sept".
      const today = CalendarDay(2027, 8, 1);
      const day = CalendarDay(2027, 9, 20);
      expect(label(day, today, 'en_GB'), 'SEP');
      expect(label(day, today, 'en_US'), 'SEP');
    });
  });

  group('on a phone', () {
    testWidgets('a UK phone gets English words, three letters', (tester) async {
      usePhoneLocale(tester, const Locale('en', 'GB'));
      await pumpComponent(
        tester,
        tile(
          const CalendarDay(2027, 9, 20),
          today: const CalendarDay(2027, 8, 1),
        ),
      );
      expect(find.text('SEP'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
    });

    testWidgets('a US phone gets the weekday inside seven days', (
      tester,
    ) async {
      usePhoneLocale(tester, const Locale('en', 'US'));
      await pumpComponent(tester, tile(const CalendarDay(2026, 12, 3)));
      expect(find.text('THU'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });
  });

  group('the tones', () {
    Future<void> expectTone(
      WidgetTester tester,
      DateTileState state, {
      required Color ground,
      required Color day,
      required Color label,
    }) async {
      await pumpComponent(
        tester,
        tile(const CalendarDay(2026, 11, 28), state: state),
      );
      expect((groundOf(tester).decoration as BoxDecoration).color, ground);
      expect(inkOf(tester, '28'), day);
      expect(inkOf(tester, 'SAT'), label);
    }

    testWidgets('answered: bg, text day, text-muted label', (tester) async {
      await expectTone(
        tester,
        DateTileState.answered,
        ground: colors.bg,
        day: colors.text,
        label: colors.textMuted,
      );
    });

    testWidgets('up next: coral with on-coral', (tester) async {
      await expectTone(
        tester,
        DateTileState.upNext,
        ground: colors.coral,
        day: colors.onCoral,
        label: colors.onCoral,
      );
    });

    testWidgets('waiting on you: coral-tint, coral-ink label, text day', (
      tester,
    ) async {
      await expectTone(
        tester,
        DateTileState.waitingOnYou,
        ground: colors.coralTint,
        day: colors.text,
        label: colors.coralInk,
      );
    });

    testWidgets('a birthday: sunny-tint, sunny-ink label, text day (DateTile '
        'README; MvpHome, MvpCrew)', (tester) async {
      await expectTone(
        tester,
        DateTileState.birthday,
        ground: colors.sunnyTint,
        day: colors.text,
        label: colors.sunnyInk,
      );
    });

    testWidgets('past, as a cancelled event\'s: fill ground, text-muted day '
        'and label', (tester) async {
      await expectTone(
        tester,
        DateTileState.past,
        ground: colors.fill,
        day: colors.textMuted,
        label: colors.textMuted,
      );
    });

    test('up next wins over your answer, or the lack of one', () {
      expect(
        DateTileState.forEvent(upNext: true, answered: false),
        DateTileState.upNext,
      );
      expect(
        DateTileState.forEvent(upNext: true, answered: true),
        DateTileState.upNext,
      );
      expect(
        DateTileState.forEvent(upNext: false, answered: true),
        DateTileState.answered,
      );
      expect(
        DateTileState.forEvent(upNext: false, answered: false),
        DateTileState.waitingOnYou,
      );
    });
  });

  group("answering (Motion 5's Home card)", () {
    Future<void> answer(
      WidgetTester tester, {
      bool reduceMotion = false,
    }) async {
      for (final state in [
        DateTileState.waitingOnYou,
        DateTileState.answered,
      ]) {
        await pumpComponent(
          tester,
          tile(const CalendarDay(2026, 11, 28), state: state),
          reduceMotion: reduceMotion,
        );
      }
    }

    Color groundColor(WidgetTester tester) =>
        (groundOf(tester).decoration as BoxDecoration).color!;

    for (final reduceMotion in [false, true]) {
      testWidgets('coral-tint eases to bg, and coral-ink to text-muted, '
          'over duration-fast; the size stays${reduceMotion ? ', with '
                    'Reduce Motion on' : ''}', (tester) async {
        await answer(tester, reduceMotion: reduceMotion);
        final size = tester.getSize(find.byType(DateTile));
        expect(groundColor(tester), colors.coralTint);
        await tester.pump(AppDurations.durationFast ~/ 2);
        expect(groundColor(tester), isNot(colors.coralTint));
        expect(groundColor(tester), isNot(colors.bg));
        expect(inkOf(tester, 'SAT'), isNot(colors.coralInk));
        expect(tester.getSize(find.byType(DateTile)), size);
        final day = tester.widget<Text>(find.text('28')).style!;
        expect(day.fontSize, AppTextStyles.dateDay.fontSize);
        await tester.pump(AppDurations.durationFast);
        expect(groundColor(tester), colors.bg);
        expect(inkOf(tester, 'SAT'), colors.textMuted);
        expect(inkOf(tester, '28'), colors.text);
        expect(tester.getSize(find.byType(DateTile)), size);
      });
    }
  });

  group('the sizes', () {
    testWidgets('standard: date-tile wide, 4 taller, radius-sm, date-day', (
      tester,
    ) async {
      await pumpComponent(tester, tile(const CalendarDay(2026, 11, 28)));
      expect(
        tester.getSize(find.byType(DateTile)),
        const Size(AppSizes.dateTile, AppSizes.dateTile + AppSpacing.space1),
      );
      expect(
        (groundOf(tester).decoration as BoxDecoration).borderRadius,
        BorderRadius.circular(AppRadii.radiusSm),
      );
      final day = tester.widget<Text>(find.text('28')).style!;
      expect(day.fontSize, AppTextStyles.dateDay.fontSize);
      final label = tester.widget<Text>(find.text('SAT')).style!;
      expect(label.fontSize, AppTextStyles.micro.fontSize);
    });

    testWidgets('large: date-tile-lg wide, 4 taller, radius-md, '
        'date-day-lg', (tester) async {
      await pumpComponent(
        tester,
        tile(const CalendarDay(2026, 11, 28), size: DateTileSize.large),
      );
      expect(
        tester.getSize(find.byType(DateTile)),
        const Size(
          AppSizes.dateTileLg,
          AppSizes.dateTileLg + AppSpacing.space1,
        ),
      );
      expect(
        (groundOf(tester).decoration as BoxDecoration).borderRadius,
        BorderRadius.circular(AppRadii.radiusMd),
      );
      final day = tester.widget<Text>(find.text('28')).style!;
      expect(day.fontSize, AppTextStyles.dateDayLg.fontSize);
    });
  });

  testWidgets('screen readers skip it: the card says the date', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpComponent(tester, tile(const CalendarDay(2026, 11, 28)));
    expect(find.bySemanticsLabel(RegExp('SAT|28')), findsNothing);
    semantics.dispose();
  });

  group('at every text size', () {
    setUpAll(loadRoboto);

    for (final width in [smallPhone, largePhone]) {
      for (final scale in phoneTextScales) {
        for (final size in DateTileSize.values) {
          testWidgets('${size.name} holds at $width wide and ${scale}x text: '
              'it grows, nothing clips', (tester) async {
            await pumpComponent(
              tester,
              // Wednesday, the widest weekday, and a two-digit day.
              tile(const CalendarDay(2026, 12, 2), size: size),
              width: width,
              textScale: scale,
            );
            expect(tester.takeException(), isNull);
            final box = tester.getRect(find.byType(DateTile));
            final token = size == DateTileSize.large
                ? AppSizes.dateTileLg
                : AppSizes.dateTile;
            expect(box.width, greaterThanOrEqualTo(token));
            expect(box.height, greaterThanOrEqualTo(token + AppSpacing.space1));
            for (final words in ['WED', '2']) {
              final text = tester.getRect(find.text(words));
              expect(
                box.contains(text.topLeft) &&
                    box.contains(text.bottomRight - const Offset(0.01, 0.01)),
                isTrue,
                reason: '"$words" runs out of the tile: $text in $box',
              );
              final paragraph = tester.renderObject<RenderParagraph>(
                find.descendant(
                  of: find.text(words),
                  matching: find.byType(RichText),
                  matchRoot: true,
                ),
              );
              expect(paragraph.didExceedMaxLines, isFalse);
            }
            expectNoBrokenWords(tester);
          });
        }
      }
    }
  });
}
