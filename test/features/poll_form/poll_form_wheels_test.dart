// Start a poll on iPhone (Sprint 1, decision 31): the Add tile opens the
// date wheel from today on, and the day it shows as it closes is offered;
// the Time row opens the time wheel, whose › goes on to Where.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/wheels.dart';
import 'poll_form_support.dart';

final iPhone = TargetPlatformVariant.only(TargetPlatform.iOS);

String get month => strings.wheelMonthLabel;
String get day => strings.wheelDayLabel;
Finder get done => find.text(strings.monthPickerDone);
Finder get nextField => find.bySemanticsLabel(strings.wheelNextField);

String said(CalendarDay day) => strings.pollFormDay(day.toDateTime());

void main() {
  setUpAll(loadRobotoAsIphoneFont);

  testWidgets('the Add tile opens the date wheel at today, not Android\'s '
      'picker, and Done offers the day it shows', (tester) async {
    final world = PollWorld();
    await world.pump(tester);
    await openPoll(tester);
    await tapShown(tester, addTile);
    expect(find.byType(DatePickerDialog), findsNothing);
    expect(pickedIn(tester, month), 'November');
    expect(pickedIn(tester, day), '28');
    // No day before today is on the wheel.
    expect(rowsOf(tester, day).first, '28');
    await turnTo(tester, day, '30');
    // Nothing is offered while it turns.
    expect(dayTiles, findsNothing);
    await tester.tap(done);
    await tester.pumpAndSettle();
    expect(offeredDays(tester), [said(const CalendarDay(2026, 11, 30))]);

    // The next opens on the day after.
    await tapShown(tester, addTile);
    expect(pickedIn(tester, month), 'December');
    expect(pickedIn(tester, day), '1');
    await tester.tap(done);
    await tester.pumpAndSettle();
    expect(offeredDays(tester), [
      said(const CalendarDay(2026, 11, 30)),
      said(const CalendarDay(2026, 12, 1)),
    ]);
  }, variant: iPhone);

  testWidgets('a wheel closed by a tap above it offers the day turned to, '
      'and one left unturned offers nothing', (tester) async {
    final world = PollWorld();
    await world.pump(tester);
    await openPoll(tester);
    await tapShown(tester, addTile);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(dayTiles, findsNothing);

    await tapShown(tester, addTile);
    await turnTo(tester, day, '29');
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(offeredDays(tester), [said(const CalendarDay(2026, 11, 29))]);
  }, variant: iPhone);

  testWidgets('the Time row opens the time wheel; its › goes on to Where', (
    tester,
  ) async {
    final world = PollWorld();
    await world.pump(tester);
    await openPoll(tester);
    await tapShown(tester, timeRow);
    expect(find.byType(TimePickerDialog), findsNothing);
    await tester.tap(nextField);
    await tester.pumpAndSettle();
    expect(find.text(strings.eventFormWhereTitle), findsOneWidget);
  }, variant: iPhone);
}
