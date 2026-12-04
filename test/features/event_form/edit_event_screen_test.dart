// Edit event (MvpEdit): the create form filled in from the event, opened
// from the host's More menu over the event page. Save changes can be
// pressed once something has changed; saving closes it back to the event
// page, which shows the change. Only the host may save.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/event_form/event_form_skeleton.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import 'event_form_support.dart';

/// Sam's Friendsgiving on Saturday, December 12, 2026 at 5 PM Central.
StartsAt get fivePmCentral => StartsAt(
  FakeTimeZone.central.momentAt(
    const CalendarDay(2026, 12, 12),
    const ClockTime(17, 0),
  ),
);

const PhoneTimeZone central = FakeTimeZone.central;

void main() {
  Future<String> pumpSamsEvent(
    WidgetTester tester,
    FormWorld world, {
    bool secretSanta = false,
    bool bringListOn = false,
  }) async {
    final id = world.addSamsEvent(
      start: fivePmCentral,
      note: 'Doors at 5, food around 6.',
      placeName: 'Jordan’s place',
      address: '214 Maple Street, Springfield',
      secretSanta: secretSanta,
      bringListOn: bringListOn,
    );
    await world.pump(tester, timeZone: central);
    return id;
  }

  testWidgets('it opens over the event page filled in from the event, as '
      'this phone reads it, with no keyboard; Save changes waits for a '
      'change', (tester) async {
    final world = FormWorld();
    final id = await pumpSamsEvent(tester, world, secretSanta: true);
    await openEdit(tester, id);
    expect(editScreen, findsOneWidget);
    expect(topBarText(strings.eventFormEditTitle), findsOneWidget);
    expect(find.byType(AppTabBar).hitTestable(), findsNothing);
    expect(textIn(tester, nameField), 'Friendsgiving');
    expect(valueOf(tester, dateRow), 'Sat, Dec 12');
    expect(valueOf(tester, timeRow), '5:00 PM');
    final where = tester.widget<AppSummaryField>(whereField);
    expect(where.title, 'Jordan’s place');
    expect(where.detail, '214 Maple Street, Springfield');
    expect(textIn(tester, noteField), 'Doors at 5, food around 6.');
    expect(tester.widget<AppSwitch>(santaSwitch).value, isTrue);
    expect(
      tester.widget<EditableText>(editableIn(nameField)).focusNode.hasFocus,
      isFalse,
    );
    // Cancel event at the bottom (MvpEditCancel; Sprint 5, decision 9).
    expect(find.text(strings.eventCancel), findsOneWidget);

    expect(find.text(strings.eventFormSave), findsOneWidget);
    expect(mainButtonEnabled(tester), isFalse);
    expect(find.text(strings.eventFormSaveHint), findsNothing);
    await type(tester, nameField, 'Friendsgiving!');
    expect(mainButtonEnabled(tester), isTrue);
    // Back as it was, nothing to save. A space at the end saves the same.
    await type(tester, nameField, 'Friendsgiving ');
    expect(mainButtonEnabled(tester), isFalse);
    await tapShown(tester, santaSwitch);
    expect(mainButtonEnabled(tester), isTrue);
  });

  testWidgets('the Bring list switch opens as the event has it; switching '
      'it off saves it off, and nothing else changes', (tester) async {
    final world = FormWorld();
    final id = await pumpSamsEvent(tester, world, bringListOn: true);
    await openEdit(tester, id);
    expect(tester.widget<AppSwitch>(bringSwitch).value, isTrue);
    expect(tester.widget<AppSwitch>(santaSwitch).value, isFalse);
    expect(mainButtonEnabled(tester), isFalse);

    await tapShown(tester, bringSwitch);
    expect(tester.widget<AppSwitch>(bringSwitch).value, isFalse);
    expect(mainButtonEnabled(tester), isTrue);
    await tapShown(tester, mainButton);

    final saved = world.events.updated.single;
    expect(saved.draft.bringList, isFalse);
    expect(saved.draft.secretSanta, isFalse);
    expect(saved.draft.title, 'Friendsgiving');
    expect(world.events.eventWith(id)!.bringListOn, isFalse);
  });

  testWidgets('an emptied name can\'t be saved, and the line under the '
      'button says why', (tester) async {
    final world = FormWorld();
    final id = await pumpSamsEvent(tester, world);
    await openEdit(tester, id);
    await type(tester, nameField, '');
    expect(mainButtonEnabled(tester), isFalse);
    expect(find.text(strings.eventFormSaveHint), findsOneWidget);
  });

  testWidgets('Save changes closes the form back to the event page, which '
      'shows the change', (tester) async {
    final world = FormWorld();
    final id = await pumpSamsEvent(tester, world);
    await openEdit(tester, id);
    await type(tester, nameField, 'Friendsgiving at Jordan’s');
    await tapShown(tester, clearTime);
    await tapShown(tester, mainButton);

    expect(editScreen, findsNothing);
    expect(locationOf(tester), AppRoutes.eventOn(AppRoutes.events, id));
    final saved = world.events.updated.single;
    expect(saved.eventId, id);
    expect(saved.draft.title, 'Friendsgiving at Jordan’s');
    expect(saved.draft.time, isNull);
    expect(saved.draft.placeName, 'Jordan’s place');
    expect(
      world.events.eventWith(id)!.start,
      const StartsOn(CalendarDay(2026, 12, 12)),
    );
    // The event page; the tabs' lists read it again when they next show.
    final page = find.byType(EventScreen);
    expect(
      find.descendant(
        of: page,
        matching: find.text('Friendsgiving at Jordan’s'),
      ),
      findsWidgets,
    );
    expect(
      find.descendant(of: page, matching: find.text('Friendsgiving')),
      findsNothing,
    );
  });

  testWidgets('a double tap on Save changes saves once', (tester) async {
    final world = FormWorld();
    final id = await pumpSamsEvent(tester, world);
    await openEdit(tester, id);
    await type(tester, nameField, 'Friendsgiving!');
    final hold = world.events.hold = Completer<void>();
    await tester.ensureVisible(mainButton);
    await tester.tap(mainButton);
    await tester.pump();
    await tester.tap(mainButton, warnIfMissed: false);
    await tester.pump();
    expect(find.text(strings.eventFormSaving), findsOneWidget);
    world.events.hold = null;
    hold.complete();
    await tester.pumpAndSettle();
    expect(world.events.updated, hasLength(1));
  });

  for (final (problem, words) in [
    (EventsProblem.unreachable, () => strings.eventFormSaveFailed),
    (EventsProblem.refused, () => strings.eventFormTextRefused),
  ]) {
    testWidgets('a save that fails, ${problem.name}, keeps the form and says '
        'so in a toast', (tester) async {
      final world = FormWorld();
      final id = await pumpSamsEvent(tester, world);
      await openEdit(tester, id);
      await type(tester, nameField, 'Friendsgiving!');
      world.events.updateFailure = EventsFailure(problem);
      await tapShown(tester, mainButton);
      expect(editScreen, findsOneWidget);
      expect(find.text(words()), findsOneWidget);
      expect(textIn(tester, nameField), 'Friendsgiving!');
      expect(world.events.eventWith(id)!.title, 'Friendsgiving');
    });
  }

  testWidgets('a save the server refuses as not theirs closes the form, and '
      'the event page says so', (tester) async {
    final world = FormWorld();
    final id = await pumpSamsEvent(tester, world);
    await openEdit(tester, id);
    await type(tester, nameField, 'Friendsgiving!');
    world.events.updateFailure = const EventsFailure(EventsProblem.notFound);
    await tapShown(tester, mainButton);
    expect(editScreen, findsNothing);
    expect(locationOf(tester), AppRoutes.eventOn(AppRoutes.events, id));
    expect(find.text(strings.eventFormNotYours), findsOneWidget);
  });

  testWidgets('someone who isn\'t the host, opening Edit by its link, is '
      'sent back to the event with the same toast', (tester) async {
    final world = FormWorld(person: jordan);
    final id = await pumpSamsEvent(tester, world);
    await openEdit(tester, id);
    expect(editScreen, findsNothing);
    expect(locationOf(tester), AppRoutes.eventOn(AppRoutes.events, id));
    expect(find.text(strings.eventFormOnlyHost), findsOneWidget);
    // Nothing was typed or saved, so it says only who can edit.
    expect(find.text(strings.eventFormNotYours), findsNothing);
    expect(world.events.updated, isEmpty);
  });

  testWidgets('while the event is read it shows the form\'s skeleton, and '
      'then the form', (tester) async {
    final world = FormWorld();
    final id = await pumpSamsEvent(tester, world);
    final hold = world.events.hold = Completer<void>();
    routerOf(tester).go(AppRoutes.editEvent(id));
    await tester.pump();
    // Past the quiet start.
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(EventFormSkeleton), findsOneWidget);
    expect(find.bySemanticsLabel(strings.eventFormLoadingLabel), findsOne);
    world.events.hold = null;
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.byType(EventFormSkeleton), findsNothing);
    expect(textIn(tester, nameField), 'Friendsgiving');
  });

  testWidgets('when the event can\'t be read it shows the error state, and '
      'Try again fills the form', (tester) async {
    final world = FormWorld();
    final id = await pumpSamsEvent(tester, world);
    world.events.eventError = const EventsFailure(EventsProblem.unreachable);
    routerOf(tester).go(AppRoutes.editEvent(id));
    await tester.pumpAndSettle();
    expect(find.text(strings.eventFormLoadFailedTitle), findsOneWidget);
    expect(find.text(strings.eventFormLoadFailedMessage), findsOneWidget);
    world.events.eventError = null;
    await tapShown(tester, find.text(strings.errorStateTryAgain));
    expect(textIn(tester, nameField), 'Friendsgiving');

    // Opened straight, Cancel goes to the event's page.
    await tester.tap(topBarText(strings.topBarCancel));
    await tester.pumpAndSettle();
    expect(locationOf(tester), AppRoutes.eventOn(AppRoutes.home, id));
  });

  testWidgets('Cancel closes the form back to the event page, saving '
      'nothing', (tester) async {
    final world = FormWorld();
    final id = await pumpSamsEvent(tester, world);
    await openEdit(tester, id);
    await type(tester, nameField, 'Something else');
    await tester.tap(topBarText(strings.topBarCancel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.eventFormDiscard));
    await tester.pumpAndSettle();
    expect(editScreen, findsNothing);
    expect(locationOf(tester), AppRoutes.eventOn(AppRoutes.events, id));
    expect(world.events.updated, isEmpty);
  });
}
