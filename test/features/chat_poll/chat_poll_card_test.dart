// The poll card in both chats (Chat piece 2, Part E; Builds 17 to 19,
// Done when 11 and 12): voting, moving the vote, taking it back, picking
// any, a friend's vote landing live, closing by whoever asked only, and
// how a closed poll reads: a win, a tie, no votes.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat_poll/chat_poll_failure.dart';

import '../chat/chat_test_kit.dart';
import '../chat/crew_chat_kit.dart';
import 'chat_poll_kit.dart';

void main() {
  testWidgets('in an event chat the poll\'s grey line shows as its card: '
      'who asked, the question, Pick one, the choices and how many voted', (
    tester,
  ) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    final message = world.askWhichPie(
      ChatRoom.event(eventId),
      voted: {
        'Pumpkin': [riley, jordan, sam],
        'Pecan': [alex],
      },
    );
    // The server's row: a grey line with no writer, its asker in data.
    expect(message.kind, ChatMessageKind.poll);
    expect(message.authorId, riley.id);
    await world.open(tester, eventId);

    expect(
      inChat(find.text('Riley asked · 11:50 AM', findRichText: true)),
      findsOneWidget,
    );
    expect(inChat(find.text(whichPie)), findsOneWidget);
    expect(inChat(find.text('Pick one')), findsOneWidget);
    expect(pollChoiceNow(tester, 'Pumpkin').count, 3);
    expect(pollChoiceNow(tester, 'Pecan').count, 1);
    expect(pollChoiceNow(tester, 'Apple').count, 0);
    // Each bar is its share of the votes.
    expect(pollChoiceNow(tester, 'Pumpkin').share, closeTo(3 / 4, 0.001));
    expect(pollChoiceNow(tester, 'Apple').share, 0);
    expect(inChat(find.text('4 of 7 voted')), findsOneWidget);
    expect(inChat(find.bySemanticsLabel('Pecan, 1')), findsOneWidget);
  });

  testWidgets('a grey line of a kind this build doesn\'t know is still '
      'left out', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    world.chat.addMessage(
      ChatMessage.fromRow({
        'id': 'odd',
        'event_id': eventId,
        'user_id': null,
        'kind': 'system',
        'body': '',
        'data': {'line': 'poll'},
        'created_at': central(11, 28, 11).toUtc().toIso8601String(),
      }),
    );
    world.say(eventId, jordan, 'Doors at 5.', central(11, 28, 11, 5));
    await world.open(tester, eventId);

    expect(inChat(find.text('Doors at 5.')), findsOneWidget);
    expect(pollChoice('Pumpkin'), findsNothing);
    expect(inChat(find.textContaining('Update')), findsNothing);
  });

  testWidgets('with Pick one, a tap votes, another moves the vote, and '
      'tapping yours takes it back (Done when 11)', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    world.askWhichPie(ChatRoom.event(eventId));
    await world.open(tester, eventId);

    await tapPollChoice(tester, 'Pumpkin');
    expect(pollChoiceNow(tester, 'Pumpkin').picked, isTrue);
    expect(pollChoiceNow(tester, 'Pumpkin').count, 1);
    expect(
      inChat(find.bySemanticsLabel('Pumpkin, 1, your answer')),
      findsOneWidget,
    );
    expect(inChat(find.text('1 of 7 voted')), findsOneWidget);

    await tapPollChoice(tester, 'Apple');
    expect(pollChoiceNow(tester, 'Pumpkin').picked, isFalse);
    expect(pollChoiceNow(tester, 'Pumpkin').count, 0);
    expect(pollChoiceNow(tester, 'Apple').picked, isTrue);

    await tapPollChoice(tester, 'Apple');
    expect(pollChoiceNow(tester, 'Apple').picked, isFalse);
    expect(pollChoiceNow(tester, 'Apple').count, 0);
    expect(inChat(find.text('0 of 7 voted')), findsOneWidget);
    expect(world.chatPolls.votes, [
      world.chatPolls.choiceId('p1', 'Pumpkin'),
      world.chatPolls.choiceId('p1', 'Apple'),
      world.chatPolls.choiceId('p1', 'Apple'),
    ]);
    expect(world.chatPolls.pollWith('p1')!.votes, isEmpty);
  });

  testWidgets('with Pick any, each tap adds a pick and a second takes it '
      'back (Done when 11)', (tester) async {
    final world = pollWorld();
    world.sayInCrew(jordan, 'Pie talk.', central(11, 28, 11));
    world.askWhichPie(world.crewRoom, many: true);
    await world.openCrewChat(tester);

    expect(inChat(find.text('Pick any')), findsOneWidget);
    await tapPollChoice(tester, 'Pumpkin');
    await tapPollChoice(tester, 'Pecan');
    expect(pollChoiceNow(tester, 'Pumpkin').picked, isTrue);
    expect(pollChoiceNow(tester, 'Pecan').picked, isTrue);
    // Two picks, one person.
    expect(inChat(find.text('1 of 7 voted')), findsOneWidget);
    expect(pollChoiceNow(tester, 'Pumpkin').share, closeTo(1 / 2, 0.001));

    await tapPollChoice(tester, 'Pumpkin');
    expect(pollChoiceNow(tester, 'Pumpkin').picked, isFalse);
    expect(pollChoiceNow(tester, 'Pecan').picked, isTrue);
    expect(world.chatPolls.pollWith('p1')!.picksOf(casey.id), {
      world.chatPolls.choiceId('p1', 'Pecan'),
    });
  });

  testWidgets('a friend\'s vote lands live: the count, the face and the '
      'line change without a pull (Done when 11)', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    world.askWhichPie(ChatRoom.event(eventId));
    await world.open(tester, eventId);
    expect(pollChoiceNow(tester, 'Pecan').count, 0);

    world.chatPolls.voteAs('p1', jordan.id, 'Pecan');
    await tester.pumpAndSettle();

    expect(pollChoiceNow(tester, 'Pecan').count, 1);
    expect(pollChoiceNow(tester, 'Pecan').faces.single.id, jordan.id);
    expect(inChat(find.text('1 of 7 voted')), findsOneWidget);
    expect(world.chatPolls.listening, [ChatRoom.event(eventId)]);

    // Moved, as a one-pick vote does: heard as "read again".
    world.chatPolls.voteAs('p1', jordan.id, 'Apple');
    await tester.pumpAndSettle();
    expect(pollChoiceNow(tester, 'Pecan').count, 0);
    expect(pollChoiceNow(tester, 'Apple').count, 1);
  });

  testWidgets('a vote that didn\'t go through goes back, and says so with '
      'Retry', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    world.askWhichPie(ChatRoom.event(eventId));
    await world.open(tester, eventId);
    world.chatPolls.failure = const ChatPollFailure(
      ChatPollProblem.unreachable,
    );

    await tapPollChoice(tester, 'Pumpkin');

    expect(pollChoiceNow(tester, 'Pumpkin').picked, isFalse);
    expect(find.text('Couldn’t save your vote.'), findsOneWidget);
    world.chatPolls.failure = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(pollChoiceNow(tester, 'Pumpkin').picked, isTrue);
  });

  testWidgets('offline the choices are dimmed and take no vote', (
    tester,
  ) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    world.askWhichPie(ChatRoom.event(eventId));
    await world.open(tester, eventId);
    world.online.online = false;
    await tester.pumpAndSettle();

    expect(pollChoiceNow(tester, 'Pumpkin').enabled, isFalse);
    await tester.tap(pollChoice('Pumpkin'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(world.chatPolls.votes, isEmpty);
  });

  testWidgets('whoever asked holds it for Close, and closed it names the '
      'winner and takes no votes (Done when 12)', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    world.askWhichPie(
      ChatRoom.event(eventId),
      asker: casey,
      voted: {
        'Pumpkin': [riley, jordan],
        'Pecan': [alex],
      },
    );
    await world.open(tester, eventId);

    await tester.longPress(inChat(find.text(whichPie)));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Reply'), findsOneWidget);
    expect(find.bySemanticsLabel('Close'), findsOneWidget);
    expect(find.bySemanticsLabel('Delete'), findsOneWidget);
    expect(find.bySemanticsLabel('Copy'), findsNothing);
    expect(find.bySemanticsLabel('Report'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();

    expect(world.chatPolls.closes, ['p1']);
    expect(inChat(find.text('Closed. Pumpkin won.')), findsOneWidget);
    expect(pollChoiceNow(tester, 'Apple').onTap, isNull);
    await tester.tap(pollChoice('Apple'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(world.chatPolls.votes, isEmpty);

    // Closed, the hold menu no longer offers Close.
    await tester.longPress(inChat(find.text(whichPie)));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Close'), findsNothing);
  });

  testWidgets('nobody else sees Close: a friend\'s poll offers Report '
      '(Done when 12)', (tester) async {
    final world = pollWorld();
    world.sayInCrew(jordan, 'Pie talk.', central(11, 28, 11));
    world.askWhichPie(world.crewRoom);
    await world.openCrewChat(tester);

    await tester.longPress(inChat(find.text(whichPie)));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Reply'), findsOneWidget);
    expect(find.bySemanticsLabel('Report'), findsOneWidget);
    expect(find.bySemanticsLabel('Close'), findsNothing);
    expect(find.bySemanticsLabel('Delete'), findsNothing);
  });

  testWidgets('a close from the asker\'s phone lands live', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    world.askWhichPie(
      ChatRoom.event(eventId),
      voted: {
        'Apple': [riley],
      },
    );
    await world.open(tester, eventId);

    world.chatPolls.closeElsewhere('p1');
    await tester.pumpAndSettle();

    expect(inChat(find.text('Closed. Apple won.')), findsOneWidget);
    expect(pollChoiceNow(tester, 'Pumpkin').onTap, isNull);
  });

  testWidgets('a closed tie names each choice that tied', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    world.askWhichPie(
      ChatRoom.event(eventId),
      voted: {
        'Pumpkin': [riley, jordan],
        'Pecan': [alex],
        'Apple': [sam, morgan],
      },
      closedAt: central(11, 28, 11, 55),
    );
    await world.open(tester, eventId);

    expect(
      inChat(find.text('Closed. Pumpkin and Apple tied.')),
      findsOneWidget,
    );
  });

  testWidgets('a three-way tie reads as a list', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    world.askWhichPie(
      ChatRoom.event(eventId),
      voted: {
        'Pumpkin': [riley],
        'Pecan': [alex],
        'Apple': [sam],
      },
      closedAt: central(11, 28, 11, 55),
    );
    await world.open(tester, eventId);

    expect(
      inChat(find.text('Closed. Pumpkin, Pecan and Apple tied.')),
      findsOneWidget,
    );
  });

  testWidgets('closed with no votes reads "Closed. No votes."', (tester) async {
    final world = pollWorld();
    world.sayInCrew(jordan, 'Pie talk.', central(11, 28, 11));
    world.askWhichPie(world.crewRoom, closedAt: central(11, 28, 11, 55));
    await world.openCrewChat(tester);

    expect(inChat(find.text('Closed. No votes.')), findsOneWidget);
  });

  testWidgets('a poll the reader can\'t read, its asker blocked, shows '
      'nothing', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    world.askWhichPie(ChatRoom.event(eventId));
    world.chatPolls.readFailure = const ChatPollFailure(
      ChatPollProblem.notFound,
    );
    await world.open(tester, eventId);

    expect(inChat(find.text(whichPie)), findsNothing);
    expect(inChat(find.text('Couldn’t load this.')), findsNothing);
  });

  testWidgets('a poll that couldn\'t be read offers Try again', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    world.askWhichPie(ChatRoom.event(eventId));
    world.chatPolls.readFailure = const ChatPollFailure(
      ChatPollProblem.unreachable,
    );
    await world.open(tester, eventId);
    expect(inChat(find.text('Couldn’t load this.')), findsOneWidget);

    world.chatPolls.readFailure = null;
    await tester.tap(inChat(find.text('Try again')));
    await tester.pumpAndSettle();
    expect(inChat(find.text(whichPie)), findsOneWidget);
  });
}
