// Create event (MvpCreate, MvpCreateEmpty): one form that needs a name and
// a day to send, and goes to everyone in the group. After Send the form
// closes and the new event's page opens on the tab it was opened from
// (decision 6). A failed send keeps the form and says so in a toast.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import 'event_form_support.dart';

void main() {
  // Real widths, so the rows lay out as on a phone.
  setUpAll(loadRoboto);

  testWidgets('it opens over the tab, full screen with no tab bar: Cancel '
      'and New event above, the keyboard on the name', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    expect(createScreen, findsOneWidget);
    expect(topBarText(strings.topBarCancel), findsOneWidget);
    expect(topBarText(strings.eventFormNewTitle), findsOneWidget);
    expect(find.byType(AppTabBar).hitTestable(), findsNothing);
    expect(
      tester.widget<EditableText>(editableIn(nameField)).focusNode.hasFocus,
      isTrue,
    );
    // The board's rows, Repeats reading Never, and the Bring list switch
    // above Secret Santa's, both off. Create has no Cancel event.
    expect(find.text(strings.eventFormRepeatsLabel), findsOneWidget);
    expect(find.text(strings.eventRepeatNever), findsOneWidget);
    expect(find.text(strings.eventCancel), findsNothing);
    expect(find.text(strings.eventFormBringList), findsOneWidget);
    expect(find.text(strings.eventFormBringListNote), findsOneWidget);
    expect(find.text(strings.eventFormSecretSanta), findsOneWidget);
    expect(find.text(strings.eventFormSecretSantaNote), findsOneWidget);
    expect(
      tester.getTopLeft(find.text(strings.eventFormBringList)).dy,
      lessThan(tester.getTopLeft(find.text(strings.eventFormSecretSanta)).dy),
    );
    expect(tester.widget<AppSwitch>(bringSwitch).value, isFalse);
    expect(tester.widget<AppSwitch>(santaSwitch).value, isFalse);
    expect(
      find.text(strings.eventFormAddHeading.toUpperCase()),
      findsOneWidget,
    );
    expect(valueOf(tester, dateRow), strings.eventFormPickADay);
    expect(valueOf(tester, timeRow), strings.eventFormAddATime);
  });

  testWidgets('Send is disabled with its hint until there is a name and a '
      'day; a name and a day alone send a day-only event', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    final send = strings.eventFormSendTo('The Usuals');
    expect(find.text(send), findsOneWidget);
    expect(mainButtonEnabled(tester), isFalse);
    expect(find.text(strings.eventFormSendHint), findsOneWidget);

    await type(tester, nameField, 'Friendsgiving');
    expect(mainButtonEnabled(tester), isFalse, reason: 'no day yet');
    expect(find.text(strings.eventFormSendHint), findsOneWidget);
    await type(tester, nameField, '   ');
    await pickDayOnAndroid(tester, 30);
    expect(mainButtonEnabled(tester), isFalse, reason: 'a blank name');

    await type(tester, nameField, 'Friendsgiving');
    expect(mainButtonEnabled(tester), isTrue);
    expect(find.text(strings.eventFormSendHint), findsNothing);
    expect(valueOf(tester, dateRow), 'Mon, Nov 30');

    await tapShown(tester, mainButton);
    expect(world.events.created, hasLength(1));
    final sent = world.events.created.single;
    expect(sent.groupId, world.groupId);
    expect(sent.draft.title, 'Friendsgiving');
    expect(sent.draft.day, const CalendarDay(2026, 11, 30));
    expect(sent.draft.time, isNull);
    expect(sent.draft.secretSanta, isFalse);
    expect(sent.draft.bringList, isFalse);
    expect(sent.eventId, firstNewEventId);
    final made = world.events.eventWith(firstNewEventId)!;
    expect(made.start, const StartsOn(CalendarDay(2026, 11, 30)));
    expect(made.creatorId, sam.id);
  });

  testWidgets('Done when: one test person creates the swap with Secret '
      'Santa on, in the group', (tester) async {
    final world = FormWorld(person: jordan);
    await world.pump(tester);
    await openCreate(tester);
    await type(tester, nameField, 'The swap');
    await pickDayOnAndroid(tester, 30);
    await tapShown(tester, santaSwitch);
    expect(tester.widget<AppSwitch>(santaSwitch).value, isTrue);
    await tapShown(tester, mainButton);

    final sent = world.events.created.single;
    expect(sent.groupId, world.groupId);
    expect(sent.draft.secretSanta, isTrue);
    expect(sent.eventId, firstNewEventId);
    final made = world.events.eventWith(firstNewEventId)!;
    expect(made.secretSanta, isTrue);
    expect(made.groupId, world.groupId);
    expect(made.creatorId, jordan.id);
  });

  testWidgets('Done when: a host creates an event with the Bring list on', (
    tester,
  ) async {
    final world = FormWorld(person: jordan);
    await world.pump(tester);
    await openCreate(tester);
    await type(tester, nameField, 'Friendsgiving');
    await pickDayOnAndroid(tester, 30);
    await tapShown(tester, bringSwitch);
    expect(tester.widget<AppSwitch>(bringSwitch).value, isTrue);
    expect(tester.widget<AppSwitch>(santaSwitch).value, isFalse);
    await tapShown(tester, mainButton);

    final sent = world.events.created.single;
    expect(sent.draft.bringList, isTrue);
    expect(sent.draft.secretSanta, isFalse);
    final made = world.events.eventWith(firstNewEventId)!;
    expect(made.bringListOn, isTrue);
    expect(made.secretSanta, isFalse);
  });

  for (final tab in [AppRoutes.home, AppRoutes.events]) {
    testWidgets('after Send the form closes and the new event\'s page opens '
        'on the tab it came from: $tab', (tester) async {
      final world = FormWorld();
      await world.pump(tester);
      await openCreate(tester, tab: tab);
      await type(tester, nameField, 'Friendsgiving');
      await pickDayOnAndroid(tester, 30);
      await tapShown(tester, mainButton);
      expect(createScreen, findsNothing);
      expect(locationOf(tester), AppRoutes.eventOn(tab, firstNewEventId));
      expect(find.byType(AppTabBar).hitTestable(), findsOneWidget);
    });
  }

  testWidgets('Cancel closes the form back to the tab, sending nothing', (
    tester,
  ) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester, tab: AppRoutes.events);
    await type(tester, nameField, 'Friendsgiving');
    await tester.tap(topBarText(strings.topBarCancel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.eventFormDiscard));
    await tester.pumpAndSettle();
    expect(createScreen, findsNothing);
    expect(locationOf(tester), AppRoutes.events);
    expect(world.events.created, isEmpty);
  });

  testWidgets('Android\'s back closes the form too', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(createScreen, findsNothing);
    expect(locationOf(tester), AppRoutes.home);
  });

  testWidgets('a double tap on Send sends once, and Send works while it '
      'does', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await type(tester, nameField, 'Friendsgiving');
    await pickDayOnAndroid(tester, 30);
    final hold = world.events.hold = Completer<void>();
    await tester.ensureVisible(mainButton);
    await tester.tap(mainButton);
    await tester.pump();
    await tester.tap(mainButton, warnIfMissed: false);
    await tester.pump();
    expect(find.text(strings.eventFormSending), findsOneWidget);
    expect(world.events.created, hasLength(1));
    hold.complete();
    world.events.hold = null;
    await tester.pumpAndSettle();
    expect(world.events.created, hasLength(1));
    expect(createScreen, findsNothing);
  });

  for (final (problem, words) in [
    (EventsProblem.unreachable, () => strings.eventFormSendFailed),
    (EventsProblem.notAMember, () => strings.eventFormSendFailed),
    (EventsProblem.refused, () => strings.eventFormTextRefused),
  ]) {
    testWidgets('a send that fails, ${problem.name}, keeps the form and '
        'says so in a toast; Retry sends again', (tester) async {
      final world = FormWorld();
      await world.pump(tester);
      await openCreate(tester);
      await type(tester, nameField, 'Friendsgiving');
      await pickDayOnAndroid(tester, 30);
      world.events.createFailure = EventsFailure(problem);
      await tapShown(tester, mainButton);
      expect(createScreen, findsOneWidget);
      expect(find.text(words()), findsOneWidget);
      expect(textIn(tester, nameField), 'Friendsgiving');
      expect(valueOf(tester, dateRow), 'Mon, Nov 30');

      world.events.createFailure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(world.events.created, hasLength(2));
      expect(createScreen, findsNothing);
    });
  }

  testWidgets('decision 23: a send that gives up but did arrive, then '
      'Retry, makes one event: both carry the id the form picked', (
    tester,
  ) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await type(tester, nameField, 'Friendsgiving');
    await pickDayOnAndroid(tester, 30);
    final hold = world.events.hold = Completer<void>();
    await tester.ensureVisible(mainButton);
    await tester.tap(mainButton);
    await tester.pump();
    // No answer for the give-up wait: the form says it couldn't send.
    await tester.pump(LoadingTiming.giveUpAfter);
    await tester.pumpAndSettle();
    expect(find.text(strings.eventFormSendFailed), findsOneWidget);
    expect(createScreen, findsOneWidget);

    // The first send gets through after all.
    world.events.hold = null;
    hold.complete();
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();

    // The phone's own ids are version 4 UUIDs: test/core/ids/.
    expect(
      [for (final sent in world.events.created) sent.eventId],
      [firstNewEventId, firstNewEventId],
    );
    expect(world.ids.handedOut, [firstNewEventId]);
    expect(
      await world.events.upcoming(world.groupId, world.clock.now()),
      hasLength(1),
    );
    expect(createScreen, findsNothing);
    expect(
      locationOf(tester),
      AppRoutes.eventOn(AppRoutes.home, firstNewEventId),
    );
  });

  /// Puts an event of Jordan's in the group with [id], as another phone
  /// that drew the same id would have.
  void jordansEventHas(FormWorld world, String id) => world.events.addEvent(
    id: id,
    groupId: world.groupId,
    creatorId: jordan.id,
    title: 'Lunch',
    start: const StartsOn(december12),
  );

  testWidgets('an id another event has (RD008) is sent again once with a '
      'fresh one, with no toast, and the new event opens', (tester) async {
    final world = FormWorld();
    jordansEventHas(world, firstNewEventId);
    await world.pump(tester);
    await openCreate(tester);
    await type(tester, nameField, 'Friendsgiving');
    await pickDayOnAndroid(tester, 30);
    await tapShown(tester, mainButton);

    expect(
      [for (final sent in world.events.created) sent.eventId],
      [firstNewEventId, secondNewEventId],
    );
    expect(find.text(strings.toastRetry), findsNothing);
    expect(find.text(strings.eventFormSendFailed), findsNothing);
    expect(createScreen, findsNothing);
    expect(
      locationOf(tester),
      AppRoutes.eventOn(AppRoutes.home, secondNewEventId),
    );
    expect(world.events.eventWith(secondNewEventId)!.title, 'Friendsgiving');
    expect(world.events.eventWith(firstNewEventId)!.title, 'Lunch');
  });

  testWidgets('a fresh id taken too says it couldn\'t send, as any failed '
      'send does, and keeps the form', (tester) async {
    final world = FormWorld();
    jordansEventHas(world, firstNewEventId);
    jordansEventHas(world, secondNewEventId);
    await world.pump(tester);
    await openCreate(tester);
    await type(tester, nameField, 'Friendsgiving');
    await pickDayOnAndroid(tester, 30);
    await tapShown(tester, mainButton);

    expect(
      [for (final sent in world.events.created) sent.eventId],
      [firstNewEventId, secondNewEventId],
    );
    expect(find.text(strings.eventFormSendFailed), findsOneWidget);
    expect(find.text(strings.toastRetry), findsOneWidget);
    expect(createScreen, findsOneWidget);
    expect(textIn(tester, nameField), 'Friendsgiving');
  });

  testWidgets('each new-event form picks its own id', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    for (final name in ['Friendsgiving', 'The swap']) {
      await openCreate(tester);
      await type(tester, nameField, name);
      await pickDayOnAndroid(tester, 30);
      await tapShown(tester, mainButton);
    }
    expect(
      [for (final sent in world.events.created) sent.eventId],
      [firstNewEventId, secondNewEventId],
    );
  });

  testWidgets('the time is the start only, and an × clears it, back to a '
      'day only', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    expect(clearTime, findsNothing);
    await type(tester, nameField, 'Friendsgiving');
    await pickDayOnAndroid(tester, 30);
    await pickTimeOnAndroid(tester, hour: 5, minute: 0, pm: true);
    expect(valueOf(tester, timeRow), '5:00 PM');
    expect(clearTime, findsOneWidget);

    await tapShown(tester, clearTime);
    expect(valueOf(tester, timeRow), strings.eventFormAddATime);
    expect(clearTime, findsNothing);
    await tapShown(tester, mainButton);
    expect(world.events.created.single.draft.time, isNull);
  });

  testWidgets('the Time row\'s value lines up with the Date row\'s: the × '
      'takes the chevron\'s box, and its tap area reaches out from it', (
    tester,
  ) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await pickDayOnAndroid(tester, 30);
    await pickTimeOnAndroid(tester, hour: 5, minute: 0, pm: true);
    Rect valueIn(Finder row) => tester.getRect(
      find.descendant(of: row, matching: find.byType(AppRowValue)),
    );
    expect(valueIn(timeRow).right, valueIn(dateRow).right);
    final chevron = tester.getRect(
      find.descendant(of: dateRow, matching: find.byType(AppRowChevron)),
    );
    final cross = tester.getRect(
      find.descendant(of: timeRow, matching: find.byType(AppRowClear)),
    );
    expect(cross, chevron.translate(0, cross.top - chevron.top));
    expect(cross.width, AppSizes.iconSm);

    // A touch tap-min in from the × 's far edge, towards the words, clears.
    await tester.tapAt(
      Offset(
        cross.right - AppSizes.tapMin + AppSpacing.space1,
        cross.center.dy,
      ),
    );
    await tester.pumpAndSettle();
    expect(valueOf(tester, timeRow), strings.eventFormAddATime);
  });

  testWidgets('a place with only an address shows the address as the main '
      'line', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await fillWhere(tester, address: '214 Maple Street');
    final line = tester.widget<Text>(
      find.descendant(of: whereField, matching: find.text('214 Maple Street')),
    );
    expect(line.style!.fontSize, AppTextStyles.bodyStrong.fontSize);
    expect(line.maxLines, isNull);
  });

  testWidgets('a time sends as that time on the day', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await type(tester, nameField, 'Friendsgiving');
    await pickDayOnAndroid(tester, 30);
    await pickTimeOnAndroid(tester, hour: 7, minute: 45, pm: false);
    expect(valueOf(tester, timeRow), '7:45 AM');
    await tapShown(tester, mainButton);
    expect(world.events.created.single.draft.time, const ClockTime(7, 45));
  });

  testWidgets('on a phone set to 24-hour time the time reads 17:00', (
    tester,
  ) async {
    final world = FormWorld();
    tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
    addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
    await world.pump(tester);
    await openCreate(tester);
    await pickTimeOnAndroid24(tester, hour: 17, minute: 0);
    expect(valueOf(tester, timeRow), '17:00');
  });

  testWidgets('the Where sheet fills the field: the place over the address', (
    tester,
  ) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await tapShown(tester, whereField);
    expect(find.text(strings.eventFormWhereTitle), findsOneWidget);
    // Decision 12: no maps line until directions come.
    expect(
      find.text('Friends tap the address to open it in their maps app.'),
      findsNothing,
    );
    final address = tester.widget<TextField>(
      find.descendant(of: addressField, matching: find.byType(TextField)),
    );
    expect(address.autofillHints, [AutofillHints.fullStreetAddress]);
    expect(address.textCapitalization, TextCapitalization.words);
    // "Jordan's place", not "Jordan's Place".
    final placeName = tester.widget<TextField>(
      find.descendant(of: placeField, matching: find.byType(TextField)),
    );
    expect(placeName.textCapitalization, TextCapitalization.sentences);
    expect(address.keyboardType, TextInputType.streetAddress);
    expect(
      tester.widget<EditableText>(editableIn(placeField)).focusNode.hasFocus,
      isTrue,
    );
    await type(tester, placeField, 'Jordan’s place');
    await type(tester, addressField, '214 Maple Street, Springfield');
    await tester.tap(find.text(strings.eventFormWhereDone));
    await tester.pumpAndSettle();

    expect(find.text(strings.eventFormWhereTitle), findsNothing);
    final where = tester.widget<AppSummaryField>(whereField);
    expect(where.title, 'Jordan’s place');
    expect(where.detail, '214 Maple Street, Springfield');
    final place = tester.getRect(find.text('Jordan’s place'));
    final line = tester.getRect(find.text('214 Maple Street, Springfield'));
    expect(line.top, greaterThanOrEqualTo(place.bottom));

    await type(tester, nameField, 'Friendsgiving');
    await pickDayOnAndroid(tester, 30);
    await tapShown(tester, mainButton);
    final sent = world.events.created.single.draft;
    expect(sent.placeName, 'Jordan’s place');
    expect(sent.address, '214 Maple Street, Springfield');
  });

  testWidgets('the address\'s next key closes the sheet and puts the '
      'keyboard on the note', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await tapShown(tester, whereField);
    await type(tester, addressField, '214 Maple Street');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(find.text(strings.eventFormWhereTitle), findsNothing);
    expect(
      tester.widget<EditableText>(editableIn(noteField)).focusNode.hasFocus,
      isTrue,
    );
  });

  testWidgets('the note takes several lines', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    final note = tester.widget<TextField>(
      find.descendant(of: noteField, matching: find.byType(TextField)),
    );
    expect(note.maxLines, isNull);
    expect(note.keyboardType, TextInputType.multiline);
    final oneLine = tester.getSize(noteField).height;
    await type(
      tester,
      noteField,
      'Doors at 5.\nFood around 6.\nBring a chair.',
    );
    expect(tester.getSize(noteField).height, greaterThan(oneLine));
    await type(tester, nameField, 'Friendsgiving');
    await pickDayOnAndroid(tester, 30);
    await tapShown(tester, mainButton);
    expect(
      world.events.created.single.draft.note,
      'Doors at 5.\nFood around 6.\nBring a chair.',
    );
  });

  testWidgets('the limits stop typing past them, counted in code points', (
    tester,
  ) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    await type(tester, nameField, 'n' * 70);
    expect(textIn(tester, nameField).runes.length, 60);
    await type(tester, noteField, 'w' * 520);
    expect(textIn(tester, noteField).runes.length, 500);
    await tapShown(tester, whereField);
    await type(tester, placeField, 'p' * 70);
    expect(textIn(tester, placeField).runes.length, 60);
    await type(tester, addressField, 'a' * 230);
    expect(textIn(tester, addressField).runes.length, 200);
  });

  testWidgets('the group name not loaded yet: the button reads Send', (
    tester,
  ) async {
    final world = FormWorld();
    world.crew.groupError = Exception('down');
    await world.pump(tester);
    await openCreate(tester);
    expect(find.text(strings.eventFormSend), findsOneWidget);
  });

  testWidgets('the main button is MvpCreate\'s: large, primary, pinned under '
      'the form at its space-4 margins', (tester) async {
    final world = FormWorld();
    await world.pump(tester);
    await openCreate(tester);
    final button = tester.getRect(mainButton);
    expect(button.left, AppSpacing.space4);
    expect(button.right, everydayPhone.size.width - AppSpacing.space4);
    expect(tester.getRect(nameField).left, AppSpacing.space4);
    final hint = tester.getRect(find.text(strings.eventFormSendHint));
    expect(hint.top - button.bottom, AppSpacing.space2);
  });
}

/// Android, on a phone set to 24-hour time: types [hour] (0 to 23) and
/// [minute] in the time picker's keyboard mode, and taps OK.
Future<void> pickTimeOnAndroid24(
  WidgetTester tester, {
  required int hour,
  required int minute,
}) async {
  await tapShown(tester, timeRow);
  final material = MaterialLocalizations.of(
    tester.element(find.byType(TimePickerDialog)),
  );
  await tester.tap(find.byTooltip(material.inputTimeModeButtonLabel));
  await tester.pumpAndSettle();
  final fields = find.descendant(
    of: find.byType(TimePickerDialog),
    matching: find.byType(TextField),
  );
  await tester.enterText(fields.at(0), '$hour');
  await tester.enterText(fields.at(1), minute.toString().padLeft(2, '0'));
  await tester.tap(find.text(material.okButtonLabel));
  await tester.pumpAndSettle();
}
