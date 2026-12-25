// Poll in the + menu and New poll (Chat piece 2, Part E; Builds 10 and
// 16, Done when 11): an event chat's + offers Poll alone, a crew chat's
// Ask who's free then Poll (under Make an event and Start a date poll,
// from Dec 16); New poll sends 2 to 6 choices, one pick or
// many, to the chat it was opened in, and the card lands in the thread.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_add_button.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat_poll/chat_poll_failure.dart';
import 'package:rounds/features/chat_poll/chat_poll_sheet.dart';

import '../../support/app_harness.dart' show largestTextScale, smallestPhone;
import '../chat/chat_test_kit.dart';
import '../chat/crew_chat_kit.dart';
import 'chat_poll_kit.dart';

void main() {
  testWidgets('an event chat has the +, and its menu holds Poll alone', (
    tester,
  ) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    await world.open(tester, eventId);

    await tester.tap(addButton);
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Poll'), findsOneWidget);
    expect(find.text('Ask a question with choices'), findsOneWidget);
    expect(find.bySemanticsLabel('Ask who’s free'), findsNothing);
  });

  testWidgets('a crew chat\'s menu has Ask who\'s free, then Poll last '
      '(Caleb, Dec 16)', (tester) async {
    final world = pollWorld();
    world.sayInCrew(jordan, 'Saturday works for me.', central(11, 28, 11));
    await world.openCrewChat(tester);

    await tester.tap(addButton);
    await tester.pumpAndSettle();

    final poll = tester.getTopLeft(find.text('Poll'));
    final ask = tester.getTopLeft(find.text('Ask who’s free').last);
    expect(ask.dy, lessThan(poll.dy));
  });

  testWidgets('offline the event chat\'s + is dimmed and opens nothing', (
    tester,
  ) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    await world.open(tester, eventId);
    world.online.online = false;
    await tester.pumpAndSettle();

    expect(tester.widget<ChatAddButton>(addButton).enabled, isFalse);
    await tester.tap(addButton, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Poll'), findsNothing);
  });

  testWidgets('Send poll waits for a question and two choices, then sends '
      'them to the event\'s chat, and the card lands (Done when 11)', (
    tester,
  ) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    await world.open(tester, eventId);
    await openNewPoll(tester);

    expect(find.byType(ChatPollSheet), findsOneWidget);
    expect(find.text('New poll'), findsOneWidget);
    expect(
      find.text(
        'Everyone in this chat can vote, and change their vote until you '
        'close it.',
      ),
      findsOneWidget,
    );
    expect(sendPollButton(tester).onPressed, isNull);

    await tester.enterText(pollFields.at(0), ' $whichPie ');
    await tester.enterText(pollFields.at(1), 'Pumpkin');
    await tester.pump();
    expect(sendPollButton(tester).onPressed, isNull);
    await tester.enterText(pollFields.at(2), ' Pecan ');
    await tester.pump();
    expect(sendPollButton(tester).onPressed, isNotNull);

    await sendPoll(tester);

    expect(find.byType(ChatPollSheet), findsNothing);
    final start = world.chatPolls.starts.single;
    expect(start.room, ChatRoom.event(eventId));
    expect(start.question, whichPie);
    expect(start.choices, ['Pumpkin', 'Pecan']);
    expect(start.many, isFalse);
    expect(inChat(find.text(whichPie)), findsOneWidget);
    expect(
      inChat(find.text('You asked · 12 PM', findRichText: true)),
      findsOneWidget,
    );
    expect(inChat(find.text('Pick one')), findsOneWidget);
    expect(inChat(find.text('0 of 7 voted')), findsOneWidget);
  });

  testWidgets('Add a choice adds up to six, an X removes one down to two, '
      'and People can pick more than one sends many', (tester) async {
    final world = pollWorld();
    world.sayInCrew(jordan, 'Saturday works for me.', central(11, 28, 11));
    await world.openCrewChat(tester);
    await openNewPoll(tester);

    // Two to start, and no X while only two are left.
    expect(pollFields, findsNWidgets(3));
    expect(find.bySemanticsLabel('Remove this choice'), findsNothing);

    await fillPoll(tester, whichPie, [
      'Pumpkin',
      'Pecan',
      'Apple',
      'Cherry',
      'Peach',
      'Key lime',
    ]);
    expect(pollFields, findsNWidgets(7));
    expect(find.text('Add a choice'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Remove Cherry'));
    await tester.pumpAndSettle();
    expect(pollFields, findsNWidgets(6));
    expect(find.text('Add a choice'), findsOneWidget);

    await tester.tap(find.byType(AppSwitch));
    await tester.pumpAndSettle();
    await sendPoll(tester);

    final start = world.chatPolls.starts.single;
    expect(start.room, world.crewRoom);
    expect(start.choices, ['Pumpkin', 'Pecan', 'Apple', 'Peach', 'Key lime']);
    expect(start.many, isTrue);
    expect(inChat(find.text('Pick any')), findsOneWidget);
  });

  testWidgets('a poll that didn\'t go through, or was refused, says so '
      'under the question, and the sheet stays', (tester) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    await world.open(tester, eventId);
    world.chatPolls.failure = const ChatPollFailure(
      ChatPollProblem.unreachable,
    );
    await openNewPoll(tester);
    await fillPoll(tester, whichPie, ['Pumpkin', 'Pecan']);
    await sendPoll(tester);

    expect(find.byType(ChatPollSheet), findsOneWidget);
    expect(
      find.text('Couldn’t send the poll. Check your connection and try again.'),
      findsOneWidget,
    );

    world.chatPolls.failure = const ChatPollFailure(ChatPollProblem.refused);
    await sendPoll(tester);
    expect(
      find.text('That poll can’t be sent. Try different words.'),
      findsOneWidget,
    );

    // A retry sends the same client id, so it never starts two.
    world.chatPolls.failure = null;
    await sendPoll(tester);
    expect(find.byType(ChatPollSheet), findsNothing);
    expect(world.chatPolls.starts.map((s) => s.clientId).toSet(), hasLength(1));
  });

  testWidgets('New poll holds at the largest text on a small phone', (
    tester,
  ) async {
    final world = pollWorld();
    final eventId = world.friendsgiving();
    await world.open(
      tester,
      eventId,
      phone: smallestPhone,
      textScale: largestTextScale,
    );
    await openNewPoll(tester);
    await fillPoll(tester, whichPie, ['Pumpkin', 'Pecan', 'Apple']);

    expect(tester.takeException(), isNull);
    expect(find.byType(AppButton), findsWidgets);
  });
}
