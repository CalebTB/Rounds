// The crew chat's card on the Crew tab (V2CrewChatCard; Chat piece 2,
// Builds 2, Done when 1 and 2): "Crew chat", the last message with who
// sent it and when, the count of new messages, the crossed-out bell of a
// muted chat, and "Say hi to The Usuals" with nothing yet. Live while it
// shows; tapping it opens the crew chat over the tab bar.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/crew/crew_chat_card.dart';
import 'package:rounds/features/crew/crew_chat_count.dart';

import '../../support/app_harness.dart';
import '../../support/router_path.dart';
import '../chat/chat_test_kit.dart';
import '../chat/crew_chat_kit.dart';
import 'crew_test_kit.dart' show onCrew, openCrew;

final casey = testPeople[4];

Finder get card => onCrew(find.byType(CrewChatCard));

Finder inCard(Finder finder) => find.descendant(of: card, matching: finder);

/// The card's last line, as a screen shows it, in one piece: the newest
/// of the line's crossfade, which sits before the count's.
String lineOf(WidgetTester tester) => tester
    .widgetList<RichText>(
      find.descendant(
        of: inCard(find.byType(KeptSwitcher)).first,
        matching: find.byType(RichText),
      ),
    )
    .last
    .text
    .toPlainText();

/// Sam's world with The Usuals' crew chat read at 10:30, then three
/// messages from friends.
ChatWorld talking() {
  final world = ChatWorld(sam);
  world.chat.readAt[world.crewChatKey] = central(11, 28, 10, 30);
  world
    ..sayInCrew(alex, 'Lake day before it gets cold?', central(11, 28, 10, 22))
    ..sayInCrew(alex, 'Anyone?', central(11, 28, 10, 35))
    ..sayInCrew(riley, 'I’m in for that.', central(11, 28, 10, 40))
    ..sayInCrew(jordan, 'Saturday works for me.', central(11, 28, 10, 41));
  return world;
}

Future<void> openCrewTab(WidgetTester tester, ChatWorld world) async {
  await world.pump(tester);
  await openCrew(tester);
}

void main() {
  testWidgets('with nothing yet it says hi to the group, with no time and no '
      'count', (tester) async {
    final world = ChatWorld(sam);
    await openCrewTab(tester, world);

    expect(card, findsOneWidget);
    expect(inCard(find.text(strings.crewChatTitle)), findsOneWidget);
    expect(inCard(find.text(strings.crewChatSayHi('The Usuals'))), findsOne);
    expect(
      find.descendant(
        of: inCard(find.byType(CrewChatCount)),
        matching: find.byType(Text),
      ),
      findsNothing,
    );
    expect(lineOf(tester), 'Say hi to The Usuals');
  });

  testWidgets('shows the last message with who sent it and when, and how '
      'many came since you read it (Done when 1)', (tester) async {
    final world = talking();
    await openCrewTab(tester, world);

    expect(lineOf(tester), 'Jordan: Saturday works for me.');
    expect(inCard(find.text('10:41 AM')), findsOneWidget);
    expect(inCard(find.text('3')), findsOneWidget);
    // The card is one target; a screen reader hears "3 new" in it.
    expect(
      tester.getSemantics(inCard(find.byType(CrewChatCount))).label,
      contains(strings.chatCardNewLabel(3)),
    );
    // The sender's name is in `text`, the words in `text-muted`.
    final line = tester
        .widgetList<RichText>(inCard(find.byType(RichText)))
        .firstWhere((text) => text.text.toPlainText().startsWith('Jordan:'));
    final spans = (line.text as TextSpan).children!.first as TextSpan;
    final sender = spans.children!.first as TextSpan;
    expect(sender.text, 'Jordan: ');
    expect(sender.style?.color, isNot(line.text.style?.color));
  });

  testWidgets('your own last message reads You, and an older day its day', (
    tester,
  ) async {
    final world = ChatWorld(sam)
      ..sayInCrew(sam, 'See you all\nthere', central(11, 27, 19, 5));
    await openCrewTab(tester, world);

    expect(lineOf(tester), 'You: See you all there');
    expect(inCard(find.text('Yesterday')), findsOneWidget);
    expect(inCard(find.byType(CrewChatCount)), findsOneWidget);
    expect(inCard(find.text('1')), findsNothing);
  });

  testWidgets('a muted crew chat shows its bell crossed out', (tester) async {
    final world = talking();
    world.chat.muted.add(world.crewChatKey);
    await openCrewTab(tester, world);

    expect(
      tester
          .widgetList<AppIcon>(inCard(find.byType(AppIcon)))
          .map((icon) => icon.icon),
      contains(AppIcons.bellOff),
    );
    final bell = tester
        .widgetList<AppIcon>(inCard(find.byType(AppIcon)))
        .firstWhere((icon) => icon.icon == AppIcons.bellOff);
    expect(bell.semanticLabel, strings.chatMuted);
  });

  testWidgets('a message that lands while it shows changes its line and its '
      'count, with no pull down (Done when 2)', (tester) async {
    final world = talking();
    await openCrewTab(tester, world);
    expect(inCard(find.text('3')), findsOneWidget);

    world.sayInCrew(casey, 'Bringing the kayak.', central(11, 28, 11, 50));
    world.chat.announce(world.crewChatKey);
    await tester.pump();
    await tester.pump();
    // Midway the old line fades out under the new one.
    expect(inCard(find.byType(RichText)).evaluate().length, greaterThan(3));
    await tester.pumpAndSettle();

    expect(lineOf(tester), 'Casey: Bringing the kayak.');
    expect(inCard(find.text('11:50 AM')), findsOneWidget);
    expect(inCard(find.text('4')), findsOneWidget);
  });

  testWidgets('a change in an event\'s chat leaves the card as it is', (
    tester,
  ) async {
    final world = talking();
    final id = world.friendsgiving();
    await openCrewTab(tester, world);
    final reads = world.chat.summaryReads;

    world.say(id, jordan, 'Pie?', central(11, 28, 11, 50));
    world.chat.announce(id);
    await tester.pumpAndSettle();
    expect(world.chat.summaryReads, reads);
    expect(lineOf(tester), 'Jordan: Saturday works for me.');
  });

  testWidgets('tapping it opens the crew chat over the tab bar; back comes '
      'to the Crew tab, the count read again and the line its newest '
      '(Done when 2)', (tester) async {
    final world = talking();
    await openCrewTab(tester, world);

    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(
      routerPath(tester),
      AppRoutes.crewChatOn(AppRoutes.crew, world.groupId),
    );
    final chat = tester.widget<ChatScreen>(find.byType(ChatScreen));
    expect(chat.room, ChatRoom.group(world.groupId));
    expect(find.byType(AppTabBar).hitTestable(), findsNothing);
    expect(inChat(find.text('Saturday works for me.')), findsOneWidget);
    await type(tester, 'I’m in.');
    await tapSend(tester);

    await tester.tap(
      inChat(find.bySemanticsLabel(strings.topBarBack(strings.tabCrew))),
    );
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.crew);
    expect(find.byType(AppTabBar).hitTestable(), findsOneWidget);
    expect(inCard(find.byType(CrewChatCount)), findsOneWidget);
    expect(inCard(find.text('3')), findsNothing);
    expect(lineOf(tester), 'You: I’m in.');
  });

  testWidgets('a summary that can\'t be read leaves the heading, and the card '
      'still opens the chat', (tester) async {
    final world = talking();
    world.chat.summaryFailure = const ChatFailure(ChatFailureKind.offline);
    await openCrewTab(tester, world);

    expect(inCard(find.text(strings.crewChatTitle)), findsOneWidget);
    expect(inCard(find.text('Saturday works for me.')), findsNothing);
    world.chat.summaryFailure = null;
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('a group of just you has no crew chat card, as it has no '
      'birthdays strip', (tester) async {
    final world = ChatWorld(sam, members: [sam]);
    await openCrewTab(tester, world);
    expect(card, findsNothing);
  });

  testWidgets('the count pops in on coral, its number never scaled, and '
      'with Reduce Motion it only fades', (tester) async {
    final world = ChatWorld(sam);
    await openCrewTab(tester, world);

    world.sayInCrew(jordan, 'Hi', central(11, 28, 11, 55));
    world.chat.announce(world.crewChatKey);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final scales = find.descendant(
      of: inCard(find.byType(CrewChatCount)),
      matching: find.byType(ScaleTransition),
    );
    expect(scales, findsOneWidget);
    expect(find.descendant(of: scales, matching: find.text('1')), findsNothing);
    await tester.pumpAndSettle();
    expect(inCard(find.text('1')), findsOneWidget);
  });
}
