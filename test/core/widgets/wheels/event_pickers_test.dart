// An event's day and time open the phone's own pickers (Sprint 1, decision
// 31): iPhone's wheels, Android's Material date and time pickers. The form
// never asks which phone it is on.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/wheels/event_pickers.dart';
import 'package:rounds/core/widgets/wheels/wheel_column.dart';

import '../../../support/app_harness.dart' show strings;
import '../../../support/fake_clock.dart' show testToday;
import '../../../support/wheels.dart';
import '../harness.dart';

late BuildContext page;
final days = <DateTime>[];
final times = <TimeOfDay>[];

Future<void> pumpPage(WidgetTester tester, TargetPlatform platform) =>
    pumpComponent(
      tester,
      Builder(
        builder: (context) {
          page = context;
          return const SizedBox.shrink();
        },
      ),
      platform: platform,
    );

/// Today on the test clock, Saturday, November 28, 2026, at noon.
Future<void> pickDay(DateTime? day) =>
    pickEventDay(page, day: day, today: testToday, onChanged: days.add);

Future<void> pickTime(TimeOfDay? time) => pickEventTime(
  page,
  time: time,
  now: TimeOfDay.fromDateTime(testToday),
  onChanged: times.add,
);

void main() {
  setUp(() {
    days.clear();
    times.clear();
  });

  group('on iPhone', () {
    testWidgets('the day opens the date wheel, from today, and fills in as '
        'it turns', (tester) async {
      await pumpPage(tester, TargetPlatform.iOS);
      unawaited(pickDay(null));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsNothing);
      expect(pickedIn(tester, strings.wheelDayLabel), '28');
      expect(rowsOf(tester, strings.wheelDayLabel).first, '28');
      await turn(tester, strings.wheelDayLabel, 1);
      expect(days.last, DateTime(2026, 11, 29));
    });

    testWidgets('the time opens the time wheel, at the time now with none '
        'yet', (tester) async {
      await pumpPage(tester, TargetPlatform.iOS);
      unawaited(pickTime(null));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsNothing);
      expect(pickedIn(tester, strings.wheelHourLabel), '12');
      expect(pickedIn(tester, strings.wheelPeriodLabel), 'PM');
      await turn(tester, strings.wheelHourLabel, 5);
      expect(times.last, const TimeOfDay(hour: 17, minute: 0));
    });
  });

  group('on Android', () {
    testWidgets('the day opens Material\'s date picker on today, with no '
        'past day to pick, and OK passes the day on', (tester) async {
      await pumpPage(tester, TargetPlatform.android);
      unawaited(pickDay(null));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(find.byType(WheelColumn), findsNothing);
      final dialog = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(dialog.firstDate, DateTime(2026, 11, 28));
      expect(dialog.lastDate, DateTime(2031, 12, 31));
      expect(dialog.initialDate, DateTime(2026, 11, 28));

      // The 27th has passed: tapping it picks nothing.
      await tester.tap(find.text('27'));
      await tester.tap(find.text('30'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(materialStrings.okButtonLabel));
      await tester.pumpAndSettle();
      expect(days, [DateTime(2026, 11, 30)]);
    });

    testWidgets('a past day opens on today; Cancel passes nothing on', (
      tester,
    ) async {
      await pumpPage(tester, TargetPlatform.android);
      unawaited(pickDay(DateTime(2026, 10, 1)));
      await tester.pumpAndSettle();
      final dialog = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(dialog.initialDate, DateTime(2026, 11, 28));
      await tester.tap(find.text(materialStrings.cancelButtonLabel));
      await tester.pumpAndSettle();
      expect(days, isEmpty);
    });

    testWidgets('the time opens Material\'s time picker, and OK passes the '
        'time on', (tester) async {
      await pumpPage(tester, TargetPlatform.android);
      unawaited(pickTime(const TimeOfDay(hour: 20, minute: 15)));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      expect(find.byType(WheelColumn), findsNothing);
      await tester.tap(find.text(materialStrings.okButtonLabel));
      await tester.pumpAndSettle();
      expect(times, [const TimeOfDay(hour: 20, minute: 15)]);
    });
  });
}

MaterialLocalizations get materialStrings => MaterialLocalizations.of(page);
