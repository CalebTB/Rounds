// Create event on iPhone (Sprint 1, decision 31): the day and the time are
// picked on the wheels, and their ‹ and › move along the form's fields in
// order: the name, the day, the time, where, the note. The name's next key
// opens the day.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/widgets/wheels/wheel_column.dart';
import 'package:rounds/core/widgets/wheels/wheel_popup.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_time_zone.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../../support/wheels.dart';
import 'event_form_support.dart';

final iPhone = TargetPlatformVariant.only(TargetPlatform.iOS);

/// Noon on the test day, Saturday, November 28, on a phone in Central.
FakeClock get centralNoon => FakeClock(
  FakeTimeZone.central.momentAt(
    const CalendarDay(2026, 11, 28),
    const ClockTime(12, 0),
  ),
);

String get month => strings.wheelMonthLabel;
String get day => strings.wheelDayLabel;
String get hour => strings.wheelHourLabel;
String get minute => strings.wheelMinuteLabel;
String get period => strings.wheelPeriodLabel;

Finder get previousField => find.bySemanticsLabel(strings.wheelPreviousField);
Finder get nextField => find.bySemanticsLabel(strings.wheelNextField);
Finder get done => find.text(strings.monthPickerDone);

bool focused(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(editableIn(field)).focusNode.hasFocus;

bool get dateWheelOpen => find
    .byWidgetPredicate(
      (widget) =>
          widget is WheelColumn && widget.label == strings.wheelDayLabel,
    )
    .evaluate()
    .isNotEmpty;

bool get timeWheelOpen => find
    .byWidgetPredicate(
      (widget) =>
          widget is WheelColumn && widget.label == strings.wheelHourLabel,
    )
    .evaluate()
    .isNotEmpty;

void main() {
  setUpAll(loadRobotoAsIphoneFont);

  testWidgets('the name\'s next key opens the date wheel at today; turning '
      'it fills the Date row', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await type(tester, nameField, 'Friendsgiving');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(dateWheelOpen, isTrue);
    expect(find.byType(DatePickerDialog), findsNothing);
    expect(pickedIn(tester, month), 'November');
    expect(pickedIn(tester, day), '28');
    await turnTo(tester, day, '30');
    expect(valueOf(tester, dateRow), 'Mon, Nov 30');
    await tester.tap(done);
    await tester.pumpAndSettle();
    expect(dateWheelOpen, isFalse);
    expect(mainButtonEnabled(tester), isTrue);
  }, variant: iPhone);

  testWidgets('› and ‹ move along the fields: the day, the time, then the '
      'Where sheet; back from the time to the day, and from the day to the '
      'name', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await tapShown(tester, dateRow);
    expect(dateWheelOpen, isTrue);

    // ›: the day closes and the time opens, at the time now.
    await tester.tap(nextField);
    await tester.pumpAndSettle();
    expect(dateWheelOpen, isFalse);
    expect(timeWheelOpen, isTrue);
    expect(pickedIn(tester, hour), '12');
    expect(pickedIn(tester, period), 'PM');

    // ‹: back to the day.
    await tester.tap(previousField);
    await tester.pumpAndSettle();
    expect(timeWheelOpen, isFalse);
    expect(dateWheelOpen, isTrue);

    // ‹ again: back to the name, with the keyboard.
    await tester.tap(previousField);
    await tester.pumpAndSettle();
    expect(dateWheelOpen, isFalse);
    expect(focused(tester, nameField), isTrue);

    // From the time, › opens the Where sheet with the keyboard on the place.
    await tapShown(tester, timeRow);
    expect(timeWheelOpen, isTrue);
    await tester.tap(nextField);
    await tester.pumpAndSettle();
    expect(timeWheelOpen, isFalse);
    expect(find.text(strings.eventFormWhereTitle), findsOneWidget);
    expect(focused(tester, placeField), isTrue);
  }, variant: iPhone);

  testWidgets('the time wheel fills the Time row as it turns, and its × '
      'clears it', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await tapShown(tester, timeRow);
    await turnTo(tester, hour, '5');
    await turnTo(tester, minute, '30');
    expect(valueOf(tester, timeRow), '5:30 PM');
    await tester.tap(done);
    await tester.pumpAndSettle();
    await tapShown(tester, clearTime);
    expect(valueOf(tester, timeRow), strings.eventFormAddATime);
  }, variant: iPhone);

  testWidgets('Done when: made at 8 PM Central, the event is stored as 02:00 '
      'UTC the next day, and a phone on Eastern opens it in Edit at 9 PM', (
    tester,
  ) async {
    final world = FormWorld(clock: centralNoon);
    await world.pump(tester, timeZone: FakeTimeZone.central);
    await openCreate(tester);
    await type(tester, nameField, 'Friendsgiving');
    await tapShown(tester, dateRow);
    await turnTo(tester, month, 'December');
    await turnTo(tester, day, '12');
    await tester.tap(done);
    await tester.pumpAndSettle();
    await tapShown(tester, timeRow);
    await turnTo(tester, hour, '8');
    await turnTo(tester, minute, '00');
    await turnTo(tester, period, 'PM');
    await tester.tap(done);
    await tester.pumpAndSettle();
    expect(valueOf(tester, timeRow), '8:00 PM');
    await tapShown(tester, mainButton);

    final sent = world.events.created.single;
    expect(sent.eventId, firstNewEventId);
    expect(sent.draft.day, const CalendarDay(2026, 12, 12));
    expect(sent.draft.time, const ClockTime(20, 0));
    final stored = world.events.eventWith(firstNewEventId)!;
    expect(stored.start, StartsAt(DateTime.utc(2026, 12, 13, 2)));

    // Sam's phone, now on Eastern.
    await world.pump(tester, timeZone: FakeTimeZone.eastern);
    await openEdit(tester, firstNewEventId);
    expect(editScreen, findsOneWidget);
    expect(valueOf(tester, dateRow), 'Sat, Dec 12');
    expect(valueOf(tester, timeRow), '9:00 PM');
  }, variant: iPhone);
  // The form makes room for an open wheel, as it does for the keyboard,
  // and keeps the Date and Time rows above it: both when they fit there,
  // else the row tapped.
  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      for (final (name, row) in [
        ('Date', () => dateRow),
        ('Time', () => timeRow),
      ]) {
        testWidgets('the $name row sits above the open wheel on the '
            '${phone.name} at ${scale}x text', (tester) async {
          final world = FormWorld();
          await world.pump(tester, phone: phone, textScale: scale);
          await openCreate(tester);
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          await tapShown(tester, row());
          expect(tester.takeException(), isNull);
          // The popup keeps the status bar's inset above what it draws.
          final popup = tester.getRect(find.byType(WheelPopup));
          final wheel = Rect.fromLTRB(
            popup.left,
            popup.top + phone.safeArea.top,
            popup.right,
            popup.bottom,
          );
          expect(wheel.height, lessThanOrEqualTo(phone.size.height / 2 + 0.01));
          final tapped = tester.getRect(row());
          final scrollTop = tester.getRect(find.byType(Scrollable).first).top;
          final room = wheel.top - AppSpacing.space4 - scrollTop;
          if (tapped.height <= room) {
            expect(tapped.top, greaterThanOrEqualTo(scrollTop - 0.01));
            expect(
              tapped.bottom,
              lessThanOrEqualTo(wheel.top - AppSpacing.space4 + 0.01),
            );
          } else {
            // Taller than the room left between the top bar and the wheel
            // (at about 3.1x on the smallest phone): its first line shows.
            expect(tapped.top, greaterThanOrEqualTo(scrollTop - 0.01));
            expect(tapped.top, lessThan(wheel.top));
          }
          final both = tester
              .getRect(dateRow)
              .expandToInclude(tester.getRect(timeRow));
          if (both.height <= room) {
            expect(both.top, greaterThanOrEqualTo(scrollTop - 0.01));
            expect(
              both.bottom,
              lessThanOrEqualTo(wheel.top - AppSpacing.space4 + 0.01),
            );
          }
          expectNoBrokenWords(tester);
        }, variant: iPhone);
      }
    }
  }
}
