// Start a poll (MvpPollNew, MvpPollNewEmpty): a name, 2 to 5 days from the
// shared limits, one time for every day, where and a note. Send poll stays
// off until there is a name and the fewest days; after Send the form closes
// and the new poll's page opens on the tab it was opened from. A failed
// send keeps the form and says so in a toast.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/config/group_limits.dart';
import 'package:rounds/core/config/poll_limits.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../../support/real_font.dart';
import 'poll_form_support.dart';

const nov30 = CalendarDay(2026, 11, 30);
const dec4 = CalendarDay(2026, 12, 4);
const dec5 = CalendarDay(2026, 12, 5);

String said(CalendarDay day) => strings.pollFormDay(day.toDateTime());

/// Gives the poll a name and offers Nov 30 and Dec 4: enough to send.
Future<void> fillTheFewest(WidgetTester tester) async {
  await type(tester, nameField, 'Game night');
  await addDayOnAndroid(tester, 30);
  await addDayOnAndroid(tester, 4);
}

/// Ends a send held on [hold] with a failure, so the form stays: the
/// poll's own page and its card on the tab are Builder B's and C's, and
/// these tests are about what the form sends.
Future<void> failHeldSend(
  WidgetTester tester,
  PollWorld world,
  Completer<void> hold,
) async {
  world.polls
    ..createFailure = const EventsFailure(EventsProblem.unreachable)
    ..hold = null;
  hold.complete();
  await tester.pumpAndSettle();
  expect(find.text(strings.pollFormSendFailed), findsOneWidget);
  expect(pollScreen, findsOneWidget);
}

void main() {
  setUpAll(loadRoboto);

  testWidgets('it opens over the tab, full screen with no tab bar: Cancel '
      'and Find a date above, the keyboard on the name, and the empty form '
      'as MvpPollNewEmpty draws it', (tester) async {
    final world = PollWorld();
    await world.pump(tester);
    await openPoll(tester);
    expect(pollScreen, findsOneWidget);
    expect(topBarText(strings.topBarCancel), findsOneWidget);
    expect(topBarText(strings.pollFormTitle), findsOneWidget);
    expect(find.byType(AppTabBar).hitTestable(), findsNothing);
    expect(
      tester.widget<EditableText>(editableIn(nameField)).focusNode.hasFocus,
      isTrue,
    );
    expect(
      find.text(strings.pollFormDaysHeading.toUpperCase()),
      findsOneWidget,
    );
    expect(addTile, findsOneWidget);
    expect(find.text(strings.pollFormAdd), findsOneWidget);
    expect(dayTiles, findsNothing);
    expect(find.text(strings.pollFormTimeNote), findsOneWidget);
    expect(valueOf(tester, timeRow), strings.eventFormAddATime);
    expect(whereField, findsOneWidget);
    expect(noteField, findsOneWidget);
    // Create event's other rows aren't on a poll.
    expect(find.text(strings.eventFormDateLabel), findsNothing);
    expect(find.text(strings.eventFormRepeatsLabel), findsNothing);
    expect(find.text(strings.eventFormSecretSanta), findsNothing);
    expect(find.text(strings.pollFormSendTo('The Usuals')), findsOneWidget);
    expect(mainButtonEnabled(tester), isFalse);
    expect(pollHint, 'Add a name and at least 2 days. You can offer up to 5.');
    expect(find.text(pollHint), findsOneWidget);
  });

  testWidgets('Done when: a poll can\'t be sent with 1 day; Send poll comes '
      'on with a name and 2 days, and the line under it says what happens '
      'next', (tester) async {
    final world = PollWorld();
    await world.pump(tester);
    await openPoll(tester);
    await type(tester, nameField, 'Game night');
    await addDayOnAndroid(tester, 30);
    expect(offeredDays(tester), [said(nov30)]);
    expect(mainButtonEnabled(tester), isFalse, reason: 'one day');
    expect(find.text(pollHint), findsOneWidget);

    await addDayOnAndroid(tester, 4);
    expect(offeredDays(tester), [said(nov30), said(dec4)]);
    expect(mainButtonEnabled(tester), isTrue);
    expect(find.text(pollHint), findsNothing);
    expect(find.text(strings.pollFormSentNote), findsOneWidget);

    await type(tester, nameField, '   ');
    expect(mainButtonEnabled(tester), isFalse, reason: 'a blank name');
    await tapShown(tester, mainButton);
    expect(world.polls.created, isEmpty);
  });

  testWidgets('the Add tile opens the phone\'s date picker from today on, '
      'opening on the day after the last one offered', (tester) async {
    final world = PollWorld();
    await world.pump(tester);
    await openPoll(tester);
    await tapShown(tester, addTile);
    var picker = tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
    expect(CalendarDay.of(picker.firstDate), const CalendarDay(2026, 11, 28));
    expect(
      CalendarDay.of(picker.initialDate!),
      const CalendarDay(2026, 11, 28),
    );
    await tester.tap(inPicker(find.text('30')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(materialOk(tester)));
    await tester.pumpAndSettle();

    await tapShown(tester, addTile);
    picker = tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
    expect(CalendarDay.of(picker.firstDate), const CalendarDay(2026, 11, 28));
    expect(CalendarDay.of(picker.initialDate!), const CalendarDay(2026, 12, 1));
    // Cancel on the picker offers nothing.
    await tester.tap(
      inPicker(
        find.text(
          MaterialLocalizations.of(
            tester.element(find.byType(DatePickerDialog)),
          ).cancelButtonLabel,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(offeredDays(tester), [said(nov30)]);
  });

  testWidgets('the days stay in order, a day picked twice is offered once, '
      'and the remove badge takes one away', (tester) async {
    final world = PollWorld();
    await world.pump(tester);
    await openPoll(tester);
    await addDayOnAndroid(tester, 30);
    // From here the picker opens on December.
    await addDayOnAndroid(tester, 5);
    await addDayOnAndroid(tester, 4);
    expect(offeredDays(tester), [said(nov30), said(dec4), said(dec5)]);
    await addDayOnAndroid(tester, 5);
    expect(offeredDays(tester), [said(nov30), said(dec4), said(dec5)]);

    await tapShown(tester, removeBadge(said(dec4)));
    expect(offeredDays(tester), [said(nov30), said(dec5)]);
  });

  testWidgets('the Add tile goes at 5 days, and comes back when one is '
      'removed', (tester) async {
    final world = PollWorld();
    await world.pump(tester);
    await openPoll(tester);
    for (final day in [28, 29, 30]) {
      await addDayOnAndroid(tester, day);
    }
    // The picker now opens on December.
    for (final day in [1, 2]) {
      await addDayOnAndroid(tester, day);
    }
    expect(dayTiles, findsNWidgets(5));
    expect(addTile, findsNothing);

    await tapShown(tester, removeBadge(said(nov30)));
    expect(dayTiles, findsNWidgets(4));
    expect(addTile, findsOneWidget);
    expect(offeredDays(tester), isNot(contains(said(nov30))));
  });

  testWidgets('the fewest days come from the shared limits and the most '
      'from the group\'s own', (tester) async {
    final world = PollWorld();
    world.form.limits.polls = const PollLimits(minDays: 3, maxDays: 5);
    world.polls.limits = const PollLimits(minDays: 3, maxDays: 3);
    world.groupLimits.limits = const GroupLimits(
      hasPlus: false,
      anyEmoji: false,
      wishLinksMaxCount: 10,
      pollChoicesMaxCount: 6,
      pollMaxDays: 3,
      crewChat: CrewChatKeep(keepDays: 365),
      eventChat: EventChatKeep(keepDays: 7),
    );
    await world.pump(tester);
    await openPoll(tester);
    final hint = strings.pollFormHint(3, 3);
    expect(hint, 'Add a name and at least 3 days. You can offer up to 3.');
    expect(find.text(hint), findsOneWidget);
    await type(tester, nameField, 'Game night');
    await addDayOnAndroid(tester, 28);
    await addDayOnAndroid(tester, 29);
    expect(mainButtonEnabled(tester), isFalse);
    await addDayOnAndroid(tester, 30);
    expect(addTile, findsNothing);
    expect(mainButtonEnabled(tester), isTrue);
  });

  testWidgets('the time, the same for every day, is set on the phone\'s '
      'picker and can be cleared', (tester) async {
    final world = PollWorld();
    await world.pump(tester);
    await openPoll(tester);
    await pickTimeOnAndroid(tester, hour: 7, minute: 0, pm: true);
    expect(valueOf(tester, timeRow), '7:00 PM');
    await tapShown(tester, clearTime);
    expect(valueOf(tester, timeRow), strings.eventFormAddATime);
    expect(clearTime, findsNothing);
  });

  testWidgets('Send poll sends everything, trimmed, with the phone\'s zone '
      'and the id picked as the form opened', (tester) async {
    final world = PollWorld();
    await world.pump(tester, timeZone: FakeTimeZone.central);
    await openPoll(tester);
    await type(tester, nameField, '  Game night ');
    await addDayOnAndroid(tester, 30);
    await addDayOnAndroid(tester, 4);
    await pickTimeOnAndroid(tester, hour: 7, minute: 0, pm: true);
    await fillWhere(tester, place: 'Sam’s', address: '88 Orchard Lane');
    await type(tester, noteField, 'Bring a game.');
    final hold = world.polls.hold = Completer<void>();
    await tapShown(tester, mainButton);

    final sent = world.polls.created.single;
    expect(sent.draft.title, 'Game night');
    expect(sent.draft.days, [nov30, dec4]);
    expect(sent.draft.time, const ClockTime(19, 0));
    expect(sent.draft.placeName, 'Sam’s');
    expect(sent.draft.address, '88 Orchard Lane');
    expect(sent.draft.note, 'Bring a game.');
    expect(sent.zoneName, 'America/Chicago');
    expect(sent.groupId, world.form.crew.groupOf(world.form.auth.current!.id));
    expect(sent.eventId, firstNewEventId);
    await failHeldSend(tester, world, hold);
  });

  for (final tab in [AppRoutes.home, AppRoutes.events]) {
    testWidgets('after Send the form closes and the new poll\'s page opens '
        'on the tab it came from: $tab', (tester) async {
      final world = PollWorld();
      await world.pump(tester);
      await openPoll(tester, tab: tab);
      await fillTheFewest(tester);
      await tapShown(tester, mainButton);
      final made = world.form.events.eventWith(firstNewEventId)!;
      expect(made.isPolling, isTrue);
      expect(made.creatorId, sam.id);
      expect(pollScreen, findsNothing);
      expect(locationOf(tester), AppRoutes.eventOn(tab, firstNewEventId));
      expect(find.byType(AppTabBar).hitTestable(), findsOneWidget);
    });
  }

  testWidgets('a send that fails keeps everything and says so, and Retry '
      'sends the same poll again', (tester) async {
    final world = PollWorld();
    world.polls.createFailure = const EventsFailure(EventsProblem.unreachable);
    await world.pump(tester);
    await openPoll(tester);
    await fillTheFewest(tester);
    await tapShown(tester, mainButton);
    expect(find.text(strings.pollFormSendFailed), findsOneWidget);
    expect(pollScreen, findsOneWidget);
    expect(textIn(tester, nameField), 'Game night');
    expect(dayTiles, findsNWidgets(2));

    final hold = world.polls.hold = Completer<void>();
    await tester.tap(find.text(strings.toastRetry));
    await tester.pump();
    expect(world.polls.created, hasLength(2));
    expect(world.polls.created.map((sent) => sent.eventId).toSet(), {
      firstNewEventId,
    });
    await failHeldSend(tester, world, hold);
  });

  for (final (problem, words) in [
    (EventsProblem.dayPassed, strings.pollFormDayPassed),
    (EventsProblem.refused, strings.eventFormTextRefused),
    (EventsProblem.notAMember, strings.pollFormSendFailed),
  ]) {
    testWidgets('a send refused for $problem says so in the toast', (
      tester,
    ) async {
      final world = PollWorld();
      world.polls.createFailure = EventsFailure(problem);
      await world.pump(tester);
      await openPoll(tester);
      await fillTheFewest(tester);
      await tapShown(tester, mainButton);
      expect(find.text(words), findsOneWidget);
      expect(pollScreen, findsOneWidget);
    });
  }

  testWidgets('an id another event has is picked again, once, unseen', (
    tester,
  ) async {
    final world = PollWorld();
    world.form.events.addEvent(
      id: firstNewEventId,
      groupId: world.form.groupId,
      creatorId: jordan.id,
      title: 'Jordan’s',
      start: const StartsOn(dec5),
    );
    await world.pump(tester);
    await openPoll(tester);
    await fillTheFewest(tester);
    final first = world.polls.hold = Completer<void>();
    await tester.ensureVisible(mainButton);
    await tester.pumpAndSettle();
    await tester.tap(mainButton);
    await tester.pump();
    // The second send waits on its own hold, so the test sees it.
    final second = world.polls.hold = Completer<void>();
    first.complete();
    await tester.pump();
    expect(world.polls.created.map((sent) => sent.eventId), [
      firstNewEventId,
      secondNewEventId,
    ]);
    expect(find.text(strings.pollFormSendFailed), findsNothing);
    await failHeldSend(tester, world, second);
  });

  testWidgets('while it sends Send poll shows Sending and a second tap '
      'sends nothing more', (tester) async {
    final world = PollWorld();
    await world.pump(tester);
    await openPoll(tester);
    await fillTheFewest(tester);
    final hold = world.polls.hold = Completer<void>();
    await tester.ensureVisible(mainButton);
    await tester.tap(mainButton);
    await tester.pump();
    expect(find.text(strings.eventFormSending), findsOneWidget);
    await tester.tap(mainButton, warnIfMissed: false);
    await tester.pump();
    expect(world.polls.created, hasLength(1));
    await failHeldSend(tester, world, hold);
  });

  testWidgets('Cancel with nothing typed closes at once; with a day '
      'offered it asks first, and Keep editing keeps it', (tester) async {
    final world = PollWorld();
    await world.pump(tester);
    await openPoll(tester, tab: AppRoutes.events);
    await tester.tap(topBarText(strings.topBarCancel));
    await tester.pumpAndSettle();
    expect(pollScreen, findsNothing);
    expect(locationOf(tester), AppRoutes.events);

    await openPoll(tester, tab: AppRoutes.events);
    await addDayOnAndroid(tester, 30);
    await tester.tap(topBarText(strings.topBarCancel));
    await tester.pumpAndSettle();
    expect(find.text(strings.eventFormDiscardTitle), findsOneWidget);
    await tester.tap(find.text(strings.eventFormKeepEditing));
    await tester.pumpAndSettle();
    expect(pollScreen, findsOneWidget);
    expect(dayTiles, findsOneWidget);

    await tester.tap(topBarText(strings.topBarCancel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.eventFormDiscard));
    await tester.pumpAndSettle();
    expect(pollScreen, findsNothing);
    expect(world.polls.created, isEmpty);
  });

  testWidgets('Android\'s back asks first once something is typed', (
    tester,
  ) async {
    final world = PollWorld();
    await world.pump(tester);
    await openPoll(tester);
    await type(tester, nameField, 'Game night');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(strings.eventFormDiscardTitle), findsOneWidget);
    expect(pollScreen, findsOneWidget);
  });

  testWidgets('while the limits are read the form\'s skeleton shows after '
      'the quiet start; if they can\'t be, Try again reads them again', (
    tester,
  ) async {
    final world = PollWorld();
    await world.pump(tester);
    final hold = world.form.limits.hold = Completer<void>();
    world.form.limits.error = Exception('offline');
    await openPoll(tester, settle: false);
    await tester.pump(AppDurations.durationBase);
    expect(find.text(strings.pollFormLoadingLabel), findsNothing);
    await tester.pump(LoadingTiming.quietFor);
    expect(find.bySemanticsLabel(strings.pollFormLoadingLabel), findsOneWidget);
    hold.complete();
    world.form.limits.hold = null;
    await tester.pumpAndSettle();
    expect(find.text(strings.pollFormLoadFailedTitle), findsOneWidget);

    world.form.limits.error = null;
    await tester.tap(find.text(strings.errorStateTryAgain));
    await tester.pumpAndSettle();
    expect(addTile, findsOneWidget);
    expect(find.text(pollHint), findsOneWidget);
  });
}
