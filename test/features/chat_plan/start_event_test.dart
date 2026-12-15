// Chat piece 4, Part C, Done when 4 and 8: Make an event from "Leftovers
// lunch Sunday at 1?" opens New event with the banner, Leftovers lunch,
// the coming Sunday and 1:00 PM, for the chat's group (and in an event's
// chat its circle); "Same again next month?" fills only the name; sending
// makes the event with the sender as host and writes its line; backing
// out makes nothing and writes nothing.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat_plan/start_event.dart';

import '../../board_shots/board_world.dart';
import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../events/events_support.dart' show central, december;
import '../event_form/event_form_support.dart'
    show createScreen, dateRow, nameField, textIn, timeRow;
import '../split/split_kit.dart' show tapShownSettled;
import 'forms_kit.dart';

const _lunch = 'Leftovers lunch Sunday at 1?';

void main() {
  setUpAll(loadRoboto);

  testWidgets('a friend\'s message in the crew chat: the banner, the name, '
      'the coming Sunday and 1:00 PM, for The Usuals', (tester) async {
    final world = BoardWorld(money: false);
    await pumpWorld(tester, world);

    await startOn(
      tester,
      world,
      StartEvent(marker: markerOver(MarkedLines())),
      messageIn(GroupChatRoom(world.groupId), _lunch, author: jordan),
    );

    expect(createScreen, findsOneWidget);
    expect(find.text(strings.fromTheirMessage('Jordan')), findsOneWidget);
    expect(find.text(_lunch), findsOneWidget);
    expect(textIn(tester, nameField), 'Leftovers lunch');
    expect(
      find.descendant(
        of: dateRow,
        matching: find.text(strings.eventFormPickADay),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: timeRow,
        matching: find.text(strings.eventFormAddATime),
      ),
      findsNothing,
    );
    expect(find.text(strings.eventFormSendTo('The Usuals')), findsWidgets);
  });

  testWidgets('sending makes the event, Sam hosting, and writes its line', (
    tester,
  ) async {
    final world = BoardWorld(money: false);
    await pumpWorld(tester, world);
    final lines = MarkedLines();

    final started = await startOn(
      tester,
      world,
      StartEvent(marker: markerOver(lines)),
      messageIn(GroupChatRoom(world.groupId), _lunch, author: jordan),
    );
    await tapShownSettled(
      tester,
      find.text(strings.eventFormSendTo('The Usuals')).last,
    );

    final made = world.events.created.single;
    expect(made.groupId, world.groupId);
    expect(made.draft.title, 'Leftovers lunch');
    expect(made.draft.day, const CalendarDay(2026, 11, 29));
    expect(made.draft.time, const ClockTime(13, 0));
    final event = (await world.events.event(made.eventId)).event;
    expect(event.creatorId, sam.id);
    expect(createScreen, findsNothing);
    expect(started.made, isTrue);
    expect(lines.marks, [
      (messageId: 'message-1', made: ChatMade.event, madeId: made.eventId),
    ]);
  });

  testWidgets('words only: just the name, the day and time to pick', (
    tester,
  ) async {
    final world = BoardWorld(money: false);
    await pumpWorld(tester, world);

    await startOn(
      tester,
      world,
      StartEvent(marker: markerOver(MarkedLines())),
      messageIn(GroupChatRoom(world.groupId), 'Same again next month?'),
    );

    expect(find.text(strings.fromYourMessage), findsOneWidget);
    expect(textIn(tester, nameField), isNotEmpty);
    expect(
      find.descendant(
        of: dateRow,
        matching: find.text(strings.eventFormPickADay),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: timeRow,
        matching: find.text(strings.eventFormAddATime),
      ),
      findsOneWidget,
    );
  });

  testWidgets('in an event\'s chat it is for that event\'s circle', (
    tester,
  ) async {
    final world = BoardWorld(money: false, withCircles: true);
    final climb = world.events.addEvent(
      groupId: world.groupId,
      creatorId: jordan.id,
      title: 'Climb',
      start: central(december(6), 10),
      circleId: world.climbers,
    );
    await pumpWorld(tester, world);

    await startOn(
      tester,
      world,
      StartEvent(marker: markerOver(MarkedLines())),
      messageIn(EventChatRoom(climb), _lunch),
    );

    expect(find.text(strings.whosItForSendTo('Climbers')), findsWidgets);
  });

  testWidgets('Cancel, with nothing changed, closes at once: nothing made, '
      'no line', (tester) async {
    final world = BoardWorld(money: false);
    await pumpWorld(tester, world);
    final lines = MarkedLines();

    final started = await startOn(
      tester,
      world,
      StartEvent(marker: markerOver(lines)),
      messageIn(GroupChatRoom(world.groupId), _lunch),
    );
    await tapShownSettled(tester, find.text(strings.topBarCancel));

    expect(createScreen, findsNothing);
    expect(started.made, isFalse);
    expect(world.events.created, isEmpty);
    expect(lines.marks, isEmpty);
  });

  test('Make an event is ready', () {
    expect(const StartEvent().ready, isTrue);
  });

  for (final phone in [smallestPhone, largestPhone]) {
    testWidgets('it holds on a ${phone.name} at the largest text', (
      tester,
    ) async {
      final world = BoardWorld(money: false);
      await pumpWorld(tester, world, phone: phone, textScale: largestTextScale);
      await startOn(
        tester,
        world,
        const StartEvent(),
        messageIn(GroupChatRoom(world.groupId), _lunch, author: jordan),
      );
      expect(createScreen, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
