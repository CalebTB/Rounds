// The crew chat's + in the whole app (Caleb, Dec 16, 2026): it offers
// Make an event, Start a date poll, Ask who's free and Poll, in that
// order; an event's chat offers Poll alone. Make an event opens New event
// over the chat, and once it is sent the chat is back with the event's
// card at the bottom.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_add_button.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/chat_cards/live_card.dart';
import 'package:rounds/features/chat_plan/chat_plan_providers.dart';

import '../../support/app_harness.dart' show strings;
import '../../support/fake_chat_plan_repository.dart';
import '../chat/chat_test_kit.dart' hide type;
import '../chat/crew_chat_kit.dart';
import '../event_form/event_form_support.dart'
    show createScreen, nameField, pickDayOnAndroid, type;
import '../split/split_kit.dart' show tapShownSettled;

Finder get _addButton => inChat(find.byType(ChatAddButton));

/// Sam's phone, with a word from Jordan in the crew chat and the plan
/// server functions on a fake.
(ChatWorld, FakeChatPlanRepository) _crew() {
  final world = ChatWorld(sam);
  world.sayInCrew(jordan, 'Saturday works for me.', central(11, 28, 11));
  final plan = FakeChatPlanRepository(
    chat: world.chat,
    caller: () => world.auth.current?.id,
    now: () => world.clock.now().toUtc(),
  );
  world.overrides = [chatPlanRepositoryProvider.overrideWithValue(plan)];
  return (world, plan);
}

void main() {
  testWidgets('the crew chat\'s + offers Make an event, Start a date poll, '
      'Ask who\'s free and Poll, in that order', (tester) async {
    final (world, _) = _crew();
    await world.openCrewChat(tester);
    await tester.tap(_addButton);
    await tester.pumpAndSettle();

    final labels = [
      strings.chatPlanEvent,
      strings.chatPlanPoll,
      strings.crewChatAskWhosFree,
      strings.chatAddPoll,
    ];
    final tops = [
      for (final label in labels)
        tester.getTopLeft(find.bySemanticsLabel(label).last).dy,
    ];
    for (var i = 1; i < tops.length; i++) {
      expect(tops[i - 1], lessThan(tops[i]), reason: labels[i]);
    }
    expect(find.text(strings.chatAddMakeEventLine), findsOneWidget);
    expect(find.text(strings.chatAddDatePollLine), findsOneWidget);
  });

  testWidgets('an event\'s chat offers Poll alone (Caleb, Dec 15)', (
    tester,
  ) async {
    final (world, _) = _crew();
    final eventId = world.friendsgiving();
    await world.open(tester, eventId);
    await tester.tap(_addButton);
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel(strings.chatAddPoll), findsOneWidget);
    expect(find.text(strings.chatAddMakeEventLine), findsNothing);
    expect(find.text(strings.chatAddDatePollLine), findsNothing);
    expect(find.bySemanticsLabel(strings.crewChatAskWhosFree), findsNothing);
  });

  testWidgets('Make an event opens New event over the chat; once sent, the '
      'chat is back with the event\'s card at the bottom', (tester) async {
    final (world, plan) = _crew();
    await world.openCrewChat(tester);
    await tester.tap(_addButton);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(strings.chatPlanEvent).last);
    await tester.pumpAndSettle();

    expect(createScreen, findsOneWidget);
    expect(find.byType(AppTabBar), findsNothing);
    await type(tester, nameField, 'Lake day');
    await pickDayOnAndroid(tester, 30);
    await tapShownSettled(
      tester,
      find.text(strings.eventFormSendTo('The Usuals')).last,
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(createScreen, findsNothing);
    expect(find.byType(ChatScreen), findsOneWidget);
    final made = world.events.created.single;
    expect(plan.crewMarks, [
      (groupId: world.groupId, made: ChatMade.event, madeId: made.eventId),
    ]);
    final line = plan.lines.single;
    expect(line.room, ChatRoom.group(world.groupId));
    expect((line.line! as ChatLineMade).sourceId, isNull);

    final card = inChat(find.byType(LiveCard));
    expect(card, findsOneWidget);
    expect(tester.widget<LiveCard>(card).eventId, made.eventId);
    // The newest row, under Jordan's word.
    expect(
      tester.getTopLeft(card).dy,
      greaterThan(tester.getTopLeft(find.text('Saturday works for me.')).dy),
    );
  });
}
