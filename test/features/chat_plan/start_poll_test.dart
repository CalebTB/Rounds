// Chat piece 4, Part C, Done when 5 and 8: Start a date poll from "Game
// night, Fri or Sat?" opens Find a date with the banner, Game night and
// the coming Friday and Saturday (today, on the boards' Saturday); a message with no days opens it with
// none and says to add them; sending makes the poll and writes its line;
// backing out makes nothing and writes nothing.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat_plan/start_poll.dart';

import '../../board_shots/board_world.dart';
import '../../support/app_harness.dart';
import '../../support/fake_polls_repository.dart';
import '../../support/real_font.dart';
import '../event_form/event_form_support.dart' show nameField, textIn;
import '../poll_form/poll_form_support.dart' show dayTiles, pollScreen;
import '../split/split_kit.dart' show tapShownSettled;
import 'forms_kit.dart';

const _gameNight = 'Game night, Fri or Sat?';

void main() {
  setUpAll(loadRoboto);

  testWidgets('the banner, the name, and the coming Friday and Saturday as '
      'day tiles', (tester) async {
    final world = BoardWorld(money: false);
    await pumpWorld(tester, world);

    await startOn(
      tester,
      world,
      StartPoll(marker: markerOver(MarkedLines())),
      messageIn(GroupChatRoom(world.groupId), _gameNight, author: jordan),
    );

    expect(pollScreen, findsOneWidget);
    expect(find.text(strings.fromTheirMessage('Jordan')), findsOneWidget);
    expect(find.text(_gameNight), findsOneWidget);
    expect(textIn(tester, nameField), 'Game night');
    expect(dayTiles, findsNWidgets(2));
    expect(find.text(strings.pollFormDaysFromMessage), findsOneWidget);
    expect(find.text(strings.pollFormSendTo('The Usuals')), findsWidgets);
  });

  testWidgets('no days in the message: none, and the line says to add them', (
    tester,
  ) async {
    final world = BoardWorld(money: false);
    await pumpWorld(tester, world);

    await startOn(
      tester,
      world,
      StartPoll(marker: markerOver(MarkedLines())),
      messageIn(GroupChatRoom(world.groupId), 'Game night sometime?'),
    );

    expect(find.text(strings.fromYourMessage), findsOneWidget);
    expect(dayTiles, findsNothing);
    expect(find.text(strings.pollFormNoDaysFromMessage(2)), findsOneWidget);
  });

  testWidgets('sending makes the poll for the event\'s group and writes its '
      'line', (tester) async {
    final world = BoardWorld(money: false);
    final polls = FakePollsRepository(world.events);
    await pumpWorld(tester, world, polls: polls);
    final lines = MarkedLines();

    final started = await startOn(
      tester,
      world,
      StartPoll(marker: markerOver(lines)),
      messageIn(EventChatRoom(world.ids!.pizza), _gameNight),
    );
    await tapShownSettled(
      tester,
      find.text(strings.pollFormSendTo('The Usuals')).last,
    );

    final sent = polls.created.single;
    expect(sent.groupId, world.groupId);
    expect(sent.draft.title, 'Game night');
    // On the boards' Saturday at noon, Saturday is today, still to come.
    expect(sent.draft.days, const [
      CalendarDay(2026, 11, 28),
      CalendarDay(2026, 12, 4),
    ]);
    expect(pollScreen, findsNothing);
    expect(started.made, isTrue);
    expect(lines.marks, [
      (messageId: 'message-1', made: ChatMade.poll, madeId: sent.eventId),
    ]);
  });

  testWidgets('Cancel, with nothing changed, closes at once: nothing made, '
      'no line', (tester) async {
    final world = BoardWorld(money: false);
    final polls = FakePollsRepository(world.events);
    await pumpWorld(tester, world, polls: polls);
    final lines = MarkedLines();

    final started = await startOn(
      tester,
      world,
      StartPoll(marker: markerOver(lines)),
      messageIn(GroupChatRoom(world.groupId), _gameNight),
    );
    await tapShownSettled(tester, find.text(strings.topBarCancel));

    expect(pollScreen, findsNothing);
    expect(started.made, isFalse);
    expect(polls.created, isEmpty);
    expect(lines.marks, isEmpty);
  });

  test('Start a date poll is ready', () {
    expect(const StartPoll().ready, isTrue);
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
        const StartPoll(),
        messageIn(GroupChatRoom(world.groupId), _gameNight, author: jordan),
      );
      expect(pollScreen, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
