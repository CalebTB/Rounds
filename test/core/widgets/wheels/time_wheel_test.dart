// iPhone's time wheel (Sprint 1, decision 31): hour, minute and AM or PM,
// or hours 0 to 23 on a phone set to 24-hour time; minutes one at a time;
// it reports as it turns.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/wheels/time_wheel.dart';
import 'package:rounds/core/widgets/wheels/wheel_column.dart';

import '../../../support/app_harness.dart' show strings;
import '../../../support/wheels.dart';
import '../harness.dart';

late BuildContext page;
final times = <TimeOfDay>[];

Future<void> openTime(
  WidgetTester tester,
  TimeOfDay time, {
  bool twentyFourHour = false,
  VoidCallback? onNext,
}) async {
  tester.platformDispatcher.alwaysUse24HourFormatTestValue = twentyFourHour;
  addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
  await pumpComponent(
    tester,
    Builder(
      builder: (context) {
        page = context;
        return const SizedBox.shrink();
      },
    ),
  );
  unawaited(
    showTimeWheel(page, time: time, onChanged: times.add, onNext: onNext),
  );
  await tester.pumpAndSettle();
}

String get hour => strings.wheelHourLabel;
String get minute => strings.wheelMinuteLabel;
String get period => strings.wheelPeriodLabel;

void main() {
  setUp(times.clear);

  testWidgets('12-hour: hour, minute and AM or PM, the hours 12 then 1 to '
      '11', (tester) async {
    await openTime(tester, const TimeOfDay(hour: 17, minute: 5));
    expect(columnOrder(tester), [hour, minute, period]);
    expect(rowsOf(tester, hour), ['12', for (var h = 1; h <= 11; h++) '$h']);
    expect(rowsOf(tester, period), ['AM', 'PM']);
    expect(pickedIn(tester, hour), '5');
    expect(pickedIn(tester, minute), '05');
    expect(pickedIn(tester, period), 'PM');
  });

  testWidgets('24-hour: hours 00 to 23 and the minute, no AM or PM', (
    tester,
  ) async {
    await openTime(
      tester,
      const TimeOfDay(hour: 17, minute: 5),
      twentyFourHour: true,
    );
    expect(columnOrder(tester), [hour, minute]);
    expect(rowsOf(tester, hour), [
      for (var h = 0; h < 24; h++) h.toString().padLeft(2, '0'),
    ]);
    expect(pickedIn(tester, hour), '17');
    expect(wheelColumn(period), findsNothing);
  });

  testWidgets('on a UK phone in 12-hour time the words are the region\'s own', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'GB')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await openTime(tester, const TimeOfDay(hour: 9, minute: 30));
    expect(columnOrder(tester), [hour, minute, period]);
    expect(rowsOf(tester, period), ['am', 'pm']);
  });

  testWidgets('the minutes go one at a time, 00 to 59', (tester) async {
    await openTime(tester, const TimeOfDay(hour: 9, minute: 30));
    expect(rowsOf(tester, minute), [
      for (var m = 0; m < 60; m++) m.toString().padLeft(2, '0'),
    ]);
    await turn(tester, minute, 1);
    expect(times.last, const TimeOfDay(hour: 9, minute: 31));
  });

  testWidgets('it reports as it turns: the hour keeps AM or PM, and AM or '
      'PM keeps the hour', (tester) async {
    await openTime(tester, const TimeOfDay(hour: 17, minute: 0));
    await turn(tester, hour, 2);
    expect(times.last, const TimeOfDay(hour: 19, minute: 0));
    await turnTo(tester, period, 'AM');
    expect(times.last, const TimeOfDay(hour: 7, minute: 0));
    await turnTo(tester, hour, '12');
    expect(times.last, const TimeOfDay(hour: 0, minute: 0), reason: 'midnight');
    await turnTo(tester, period, 'PM');
    expect(times.last, const TimeOfDay(hour: 12, minute: 0), reason: 'noon');
  });

  testWidgets('Done keeps what shows and closes; › moves on and, left '
      'unturned, keeps nothing (decision 18)', (tester) async {
    var moved = false;
    await openTime(
      tester,
      const TimeOfDay(hour: 20, minute: 0),
      onNext: () => moved = true,
    );
    await tester.tap(find.text(strings.monthPickerDone));
    await tester.pumpAndSettle();
    expect(find.byType(WheelColumn), findsNothing);
    expect(times, [const TimeOfDay(hour: 20, minute: 0)]);

    unawaited(
      showTimeWheel(
        page,
        time: const TimeOfDay(hour: 20, minute: 0),
        onChanged: times.add,
        onNext: () => moved = true,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(strings.wheelNextField));
    await tester.pumpAndSettle();
    expect(moved, isTrue);
    expect(find.byType(WheelColumn), findsNothing);
    expect(times, hasLength(1), reason: 'left unturned: nothing new kept');
  });
}
