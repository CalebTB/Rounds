// Chat piece 6, Part B in the whole app: the host's "3 haven't answered"
// on an event card opens Who hasn't over the chat it sits in, a crew chat
// or an event's chat, and Back returns to that chat (found on the
// simulator, Dec 15: it pushed a path inside the tab, which built the
// tab's pages twice under the chat).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/chat_suggest/card_waiting.dart';
import 'package:rounds/features/chat_suggest/card_waiting_providers.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/waiting/who_hasnt_screen.dart';

import '../../support/fake_card_waiting_repository.dart';
import '../../support/router_path.dart';
import '../chat/chat_test_kit.dart';
import '../chat/crew_chat_kit.dart';
import '../headcount/headcount_kit.dart' show casey, morgan;

void main() {
  testWidgets('from a crew chat, Who hasn’t opens over the chat with no '
      'tab bar, and Back returns to the chat', (tester) async {
    final world = _hostWorld(inCrew: true);
    await world.openCrewChat(tester);
    await _opensWhoHasntAndBack(tester);
  });

  testWidgets('from an event’s chat, Who hasn’t opens over the chat with '
      'no tab bar, and Back returns to the chat', (tester) async {
    final world = _hostWorld(inCrew: false);
    await world.open(tester, 'friendsgiving');
    await _opensWhoHasntAndBack(tester);
  });
}

/// Sam's phone: Sam's "Leftovers lunch", made from Sam's message in the
/// crew chat or in Friendsgiving's chat, with Casey and Morgan waiting.
ChatWorld _hostWorld({required bool inCrew}) {
  final world = ChatWorld(sam);
  world.clock.current = central(11, 28, 12, 24);
  final key = inCrew ? world.crewChatKey : world.friendsgiving();
  final source = world.chat.addText(
    key,
    authorId: sam.id,
    body: 'Leftovers lunch Sunday at 1?',
    sentAt: central(11, 28, 12, 20),
  );
  final id = world.events.addEvent(
    id: 'leftovers',
    groupId: world.groupId,
    creatorId: sam.id,
    title: 'Leftovers lunch',
    start: StartsAt(central(11, 29, 13)),
    dayZone: zone,
  );
  world.chat.addLine(
    key,
    ChatLineMade(
      actorId: sam.id,
      actorName: null,
      made: ChatMade.event,
      sourceId: source.id,
      madeId: id,
    ),
    sentAt: central(11, 28, 12, 22),
  );
  world.overrides = [
    cardWaitingRepositoryProvider.overrideWithValue(
      FakeCardWaitingRepository(
        world.clock,
        held: {
          id: CardWaiting(
            people: [
              for (final TestPerson person in [casey, morgan])
                CardWaitingPerson(id: person.id, name: person.firstName),
            ],
          ),
        },
      ),
    ),
  ];
  return world;
}

Future<void> _opensWhoHasntAndBack(WidgetTester tester) async {
  final chat = routerPath(tester);
  final words = inChat(find.text('2 haven’t answered'));
  await tester.ensureVisible(words);
  await tester.pumpAndSettle();

  await tester.tap(words);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  expect(find.byType(WhoHasntScreen), findsOneWidget);
  // The card's event, not the chat's.
  expect(
    tester.widget<WhoHasntScreen>(find.byType(WhoHasntScreen)).eventId,
    'leftovers',
  );
  expect(find.byType(AppTabBar), findsNothing);
  // Its words in the app's style, not Flutter's underlined fallback.
  for (final text
      in find
          .descendant(
            of: find.byType(WhoHasntScreen),
            matching: find.byType(Text),
          )
          .evaluate()) {
    expect(
      DefaultTextStyle.of(text).style.decoration,
      isNot(TextDecoration.underline),
    );
  }

  await tester.tap(
    find.descendant(
      of: find.byType(WhoHasntScreen),
      matching: find.byType(TopBarBack),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(WhoHasntScreen), findsNothing);
  expect(find.byType(ChatScreen), findsOneWidget);
  expect(routerPath(tester), chat);
}
