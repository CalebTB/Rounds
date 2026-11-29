// iPhone's date wheel (Sprint 1, decision 31): one wheel with a column each
// for the month, the day and the year, in the phone's region order; a
// birthday's optional year, starting with "No year"; an event's day with
// no past days; the bar's ‹ › and Done; and the screen reader.
import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPicker, CupertinoPickerDefaultSelectionOverlay;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/wheels/date_wheel.dart';
import 'package:rounds/core/widgets/wheels/picked_date.dart';
import 'package:rounds/core/widgets/wheels/wheel_column.dart';
import 'package:rounds/core/widgets/wheels/wheel_columns.dart';

import '../../../support/app_harness.dart' show strings, testToday;
import '../../../support/wheels.dart';
import '../harness.dart';

late BuildContext page;
final birthdays = <PickedDate>[];
final days = <DateTime>[];

/// A page to open the wheels from.
Future<void> pumpPage(WidgetTester tester, {bool reduceMotion = false}) =>
    pumpComponent(
      tester,
      Builder(
        builder: (context) {
          page = context;
          return const SizedBox.shrink();
        },
      ),
      reduceMotion: reduceMotion,
    );

Future<void> openBirthday(
  WidgetTester tester, {
  int? month,
  int? day,
  int? year,
  DatePart? opensAt,
  VoidCallback? onPrevious,
  VoidCallback? onNext,
  bool settle = true,
}) async {
  unawaited(
    showBirthdayWheel(
      page,
      month: month,
      day: day,
      year: year,
      firstYear: 1900,
      lastYear: testToday.year,
      opensAt: opensAt,
      onChanged: birthdays.add,
      onPrevious: onPrevious,
      onNext: onNext,
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

Future<void> openEventDay(WidgetTester tester, {DateTime? day}) async {
  unawaited(
    showEventDayWheel(page, day: day, today: testToday, onChanged: days.add),
  );
  await tester.pumpAndSettle();
}

String get month => strings.wheelMonthLabel;
String get dayColumn => strings.wheelDayLabel;
String get year => strings.wheelYearLabel;

List<String> numbers(int from, int to) => [
  for (var n = from; n <= to; n++) '$n',
];

void main() {
  setUp(() {
    birthdays.clear();
    days.clear();
  });

  group('the columns follow the phone\'s region', () {
    testWidgets('month, day, year on a US phone', (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await pumpPage(tester);
      await openBirthday(tester, month: 3, day: 9);
      expect(columnOrder(tester), [month, dayColumn, year]);
    });

    testWidgets('day, month, year on a UK phone', (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'GB')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await pumpPage(tester);
      await openBirthday(tester, month: 3, day: 9);
      expect(columnOrder(tester), [dayColumn, month, year]);
    });

    testWidgets('a phone in a language the app doesn\'t have gets US '
        'English\'s order (decision 22)', (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('fr', 'FR')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await pumpPage(tester);
      await openEventDay(tester);
      expect(columnOrder(tester), [month, dayColumn, year]);
    });
  });

  group('a birthday', () {
    testWidgets('the Year column starts with a blank "No year" row, then '
        'runs from the earliest year to this one', (tester) async {
      await pumpPage(tester);
      await openBirthday(tester, month: 3, day: 9);
      final said = rowsOf(tester, year);
      expect(said.first, strings.wheelNoYear);
      expect(shownIn(tester, year).first, isEmpty, reason: 'blank');
      expect(said.skip(1), numbers(1900, testToday.year));
      expect(pickedIn(tester, year), strings.wheelNoYear, reason: 'none yet');
    });

    testWidgets('the Day column holds the days the month has', (tester) async {
      await pumpPage(tester);
      await openBirthday(tester, month: 4, day: 9);
      expect(rowsOf(tester, dayColumn), numbers(1, 30));
      await turnTo(tester, month, 'May');
      expect(rowsOf(tester, dayColumn), numbers(1, 31));
      await turnTo(tester, month, 'June');
      expect(rowsOf(tester, dayColumn), numbers(1, 30));
    });

    testWidgets('the 31st settles on the month\'s last day as the month '
        'turns, and the wheel shows it', (tester) async {
      await pumpPage(tester);
      await openBirthday(tester, month: 3, day: 31);
      await turnTo(tester, month, 'April');
      expect(birthdays.last, const PickedDate(month: 4, day: 30));
      expect(pickedIn(tester, dayColumn), '30');
      await tester.pumpAndSettle();
      final wheel = tester.widget<CupertinoPicker>(wheelIn(dayColumn));
      expect(wheel.scrollController!.selectedItem, 29);
    });

    testWidgets('February 29 is offered with no year and in a leap year, '
        'and not in any other', (tester) async {
      await pumpPage(tester);
      await openBirthday(tester, month: 2, day: 29);
      expect(rowsOf(tester, dayColumn), numbers(1, 29), reason: 'no year');

      await turnTo(tester, year, '2001');
      expect(rowsOf(tester, dayColumn), numbers(1, 28));
      expect(birthdays.last, const PickedDate(month: 2, day: 28, year: 2001));

      await turnTo(tester, year, '2000');
      expect(rowsOf(tester, dayColumn), numbers(1, 29), reason: 'leap');
      await turnTo(tester, year, '1900');
      expect(rowsOf(tester, dayColumn), numbers(1, 28), reason: 'a century');
      await turnTo(tester, year, strings.wheelNoYear);
      expect(rowsOf(tester, dayColumn), numbers(1, 29));
      expect(birthdays.last, const PickedDate(month: 2, day: 28));
    });

    testWidgets('it reports as it turns, then Done keeps it and closes', (
      tester,
    ) async {
      await pumpPage(tester);
      await openBirthday(tester, month: 3, day: 9);
      expect(birthdays, isEmpty, reason: 'nothing turned yet');
      await turn(tester, month, 2);
      expect(birthdays.last, const PickedDate(month: 5, day: 9));
      await turn(tester, dayColumn, 1);
      expect(birthdays.last, const PickedDate(month: 5, day: 10));
      await turnTo(tester, year, '1990');
      expect(birthdays.last, const PickedDate(month: 5, day: 10, year: 1990));

      await tester.tap(find.text(strings.monthPickerDone));
      await tester.pumpAndSettle();
      expect(find.byType(WheelColumn), findsNothing);
      expect(birthdays.last, const PickedDate(month: 5, day: 10, year: 1990));
    });

    testWidgets('Done with nothing picked yet keeps what shows: January '
        '1, no year', (tester) async {
      await pumpPage(tester);
      await openBirthday(tester);
      await tester.tap(find.text(strings.monthPickerDone));
      await tester.pumpAndSettle();
      expect(birthdays, [const PickedDate(month: 1, day: 1)]);
    });

    testWidgets('tapping outside it closes it, keeping only what was turned', (
      tester,
    ) async {
      await pumpPage(tester);
      await openBirthday(tester, month: 3, day: 9);
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(find.byType(WheelColumn), findsNothing);
      expect(birthdays, isEmpty);
    });
  });

  group('an event\'s day', () {
    testWidgets('needs its year, and offers no day before today', (
      tester,
    ) async {
      await pumpPage(tester);
      await openEventDay(tester);
      // Today is Saturday, November 28, 2026 on the test clock.
      expect(rowsOf(tester, year), numbers(2026, 2031));
      expect(rowsOf(tester, year), isNot(contains(strings.wheelNoYear)));
      expect(rowsOf(tester, month), ['November', 'December']);
      expect(rowsOf(tester, dayColumn), numbers(28, 30));
      expect(pickedIn(tester, dayColumn), '28');

      await turnTo(tester, month, 'December');
      expect(rowsOf(tester, dayColumn), numbers(1, 31));
      expect(days.last, DateTime(2026, 12, 28));

      await turnTo(tester, year, '2027');
      expect(rowsOf(tester, month).first, 'January');
      expect(rowsOf(tester, month), hasLength(12));
      await turnTo(tester, month, 'March');
      await turnTo(tester, dayColumn, '3');
      expect(days.last, DateTime(2027, 3, 3));

      // Back to this year: March 3 has passed, so it settles on today.
      await turnTo(tester, year, '2026');
      expect(days.last, DateTime(2026, 11, 28));
      expect(pickedIn(tester, month), 'November');
      expect(pickedIn(tester, dayColumn), '28');
    });

    testWidgets('offers only the days the month has', (tester) async {
      await pumpPage(tester);
      await openEventDay(tester, day: DateTime(2027, 2, 10));
      expect(rowsOf(tester, dayColumn), numbers(1, 28));
      await turnTo(tester, year, '2028');
      expect(rowsOf(tester, dayColumn), numbers(1, 29));
    });

    testWidgets('a day already past opens on today', (tester) async {
      await pumpPage(tester);
      await openEventDay(tester, day: DateTime(2026, 10, 30));
      expect(pickedIn(tester, month), 'November');
      expect(pickedIn(tester, dayColumn), '28');
      await tester.tap(find.text(strings.monthPickerDone));
      await tester.pumpAndSettle();
      expect(days, [DateTime(2026, 11, 28)]);
    });
  });

  group('the bar', () {
    testWidgets('‹ and › close the wheel and move to the form\'s previous '
        'and next field, keeping only what was turned (decision 18)', (
      tester,
    ) async {
      final moves = <String>[];
      await pumpPage(tester);
      await openBirthday(
        tester,
        month: 3,
        day: 9,
        onPrevious: () => moves.add('previous'),
        onNext: () => moves.add('next'),
      );
      await tester.tap(find.bySemanticsLabel(strings.wheelPreviousField));
      await tester.pumpAndSettle();
      expect(find.byType(WheelColumn), findsNothing);
      expect(moves, ['previous']);
      expect(birthdays, isEmpty, reason: 'not turned: nothing kept');

      await openBirthday(
        tester,
        month: 3,
        day: 9,
        onNext: () => moves.add('next'),
      );
      await turn(tester, month, 1);
      expect(birthdays, [const PickedDate(month: 4, day: 9)]);
      await tester.tap(find.bySemanticsLabel(strings.wheelNextField));
      await tester.pumpAndSettle();
      expect(find.byType(WheelColumn), findsNothing);
      expect(moves, ['previous', 'next']);
      expect(birthdays, [const PickedDate(month: 4, day: 9)], reason: 'turned');
    });

    testWidgets('an arrow with no field to go to is disabled', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester);
      await openBirthday(tester, month: 3, day: 9, onPrevious: () {});
      expect(
        tester.getSemantics(find.bySemanticsLabel(strings.wheelPreviousField)),
        isSemantics(isButton: true, isEnabled: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel(strings.wheelNextField)),
        isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
      );
      await tester.tap(find.bySemanticsLabel(strings.wheelNextField));
      await tester.pumpAndSettle();
      expect(find.byType(WheelColumn), findsNWidgets(3), reason: 'still open');
      semantics.dispose();
    });

    testWidgets('Done is drawn plainly, with no underline: the popup gives '
        'its words a Material to sit in', (tester) async {
      await pumpPage(tester);
      await openBirthday(tester, month: 3, day: 9);
      final drawn = tester
          .widget<RichText>(
            find.descendant(
              of: find.text(strings.monthPickerDone),
              matching: find.byType(RichText),
            ),
          )
          .text
          .style;
      expect(drawn?.decoration ?? TextDecoration.none, TextDecoration.none);
      expect(drawn?.color, colors.text);
    });
  });

  testWidgets('the band behind the picked rows is the theme\'s fill', (
    tester,
  ) async {
    await pumpPage(tester);
    await openBirthday(tester, month: 3, day: 9);
    final band = tester.widget<CupertinoPickerDefaultSelectionOverlay>(
      find.byType(CupertinoPickerDefaultSelectionOverlay),
    );
    expect(band.background, colors.fill);
  });

  group('a screen reader', () {
    testWidgets('hears each column as one control, its name and the row it '
        'shows, turned a row at a time', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester);
      await openBirthday(tester, month: 3, day: 9);
      expect(
        tester.getSemantics(wheelColumn(month)),
        isSemantics(
          label: month,
          value: 'March',
          increasedValue: 'April',
          decreasedValue: 'February',
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      expect(
        tester.getSemantics(wheelColumn(year)),
        isSemantics(label: year, value: strings.wheelNoYear),
      );

      tester.semantics.increase(find.semantics.byLabel(month));
      await tester.pumpAndSettle();
      expect(birthdays.last, const PickedDate(month: 4, day: 9));
      expect(
        tester.getSemantics(wheelColumn(month)),
        isSemantics(value: 'April'),
      );
      semantics.dispose();
    });

    testWidgets('it opens at the column tapped: that one has the focus and '
        'is read first, before the others and the bar', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester);
      await openBirthday(tester, month: 3, day: 9, opensAt: DatePart.day);
      expect(
        tester.getSemantics(wheelColumn(dayColumn)),
        isSemantics(label: dayColumn, isFocused: true),
      );
      for (final other in [month, year]) {
        expect(
          tester.getSemantics(wheelColumn(other)),
          isSemantics(label: other, isFocused: false),
        );
      }
      final read = [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          if (node.label.isNotEmpty) node.label,
      ];
      expect(
        read.where(
          (label) => [
            month,
            dayColumn,
            year,
            strings.wheelPreviousField,
          ].contains(label),
        ),
        [dayColumn, month, year, strings.wheelPreviousField],
      );
      // Every column still shows.
      for (final column in [month, dayColumn, year]) {
        expect(wheelColumn(column).hitTestable(), findsOneWidget);
      }
      semantics.dispose();
    });
  });

  group('motion', () {
    testWidgets('it rises as a sheet does, on easeSettle in durationBase, '
        'and leaves in durationFast (Sheet README)', (tester) async {
      await pumpPage(tester);
      await openBirthday(tester, month: 3, day: 9, settle: false);
      await tester.pump();
      final route = ModalRoute.of(tester.element(find.byType(WheelColumns)))!;
      expect(route.transitionDuration, AppDurations.durationBase);
      expect(route.reverseTransitionDuration, AppDurations.durationFast);
      final slide = tester.widget<SlideTransition>(
        find
            .ancestor(
              of: find.byType(WheelColumns),
              matching: find.byType(SlideTransition),
            )
            .first,
      );
      final halfway = AppEasing.easeSettle.transform(0.5);
      await tester.pump(AppDurations.durationBase ~/ 2);
      expect(slide.position.value.dy, moreOrLessEquals(1 - halfway));
      await tester.pump(AppDurations.durationBase ~/ 2);
      expect(slide.position.value.dy, 0);

      await tester.tap(find.text(strings.monthPickerDone));
      await tester.pump();
      await tester.pump(AppDurations.durationFast);
      expect(route.animation!.value, 0, reason: 'gone in durationFast');
      await tester.pumpAndSettle();
      expect(find.byType(WheelColumn), findsNothing);
    });

    testWidgets('it rises from the bottom, as the phone\'s own pickers do', (
      tester,
    ) async {
      await pumpPage(tester);
      await openBirthday(tester, month: 3, day: 9, settle: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final rising = tester.getRect(find.byType(WheelColumns)).top;
      await tester.pumpAndSettle();
      final risen = tester.getRect(find.byType(WheelColumns)).top;
      expect(rising, greaterThan(risen));
    });

    testWidgets('with Reduce Motion on it doesn\'t move: it fades in over '
        'durationFast', (tester) async {
      await pumpPage(tester, reduceMotion: true);
      await tester.pumpAndSettle();
      await openBirthday(tester, month: 3, day: 9, settle: false);
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      final halfway = tester.getRect(find.byType(WheelColumns)).top;
      final opacity = tester
          .widget<FadeTransition>(
            find
                .ancestor(
                  of: find.byType(WheelColumns),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value;
      expect(opacity, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(WheelColumns)).top, halfway);
    });
  });
}
