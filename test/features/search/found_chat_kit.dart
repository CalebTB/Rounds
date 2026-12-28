// The chats behind the boards' finds for "lake" (search-1 Part C): The
// Usuals' crew chat with July's lake day a long way back, and Polar
// plunge's chat with its message near the newest. Each message found has
// the id `lakeResults` gives it.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/chat/chat_jump_glow.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_new_below_pill.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/chat/chat_thread_controller.dart';
import 'package:rounds/features/crew/crew_chat_card.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/search/marked_text.dart';
import 'package:rounds/features/search/search_results.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../support/app_harness.dart';
import '../../support/fake_chat_repository.dart';
import 'search_test_kit.dart';

export '../../support/fake_chat_repository.dart';

/// What the results show for the messages the tests open.
const lakeDayWords = 'Best lake day yet. My shoulders disagree.';
const plungeWords =
    'I am not getting in that lake in January. I’ll hold the towels.';
const todayWords = 'Lake day before it gets cold?';

/// A [SearchWorld] whose chats hold what "lake" finds.
class FoundWorld extends SearchWorld {
  /// With [since] messages in the crew chat between July and this week.
  FoundWorld({super.plus, int since = 120}) {
    chat = board.chat = FakeChatRepository(
      caller: () => board.auth.current?.id,
      now: board.clock.now,
    );
    lake = lakeResults(this);
    plunge = lake.messages[1].eventId!;
    search.answers['lake'] = lake;
    _crewChat(since);
    _plungeChat();
  }

  late final FakeChatRepository chat;
  late final SearchResults lake;

  /// Polar plunge's id.
  late final String plunge;

  ChatRoom get crewRoom => ChatRoom.group(groupId);
  String get crewKey => crewRoom.storageKey;

  ChatMessage _say(
    String room,
    TestPerson writer,
    DateTime at,
    String body, {
    String? id,
    ChatReaction? reaction,
    int reacted = 0,
    bool samToo = true,
  }) {
    final message = chat.addText(
      room,
      authorId: writer.id,
      body: body,
      sentAt: at,
      id: id,
    );
    for (final person
        in testPeople
            .where((person) => person != writer && (samToo || person != sam))
            .take(reacted)) {
      chat.addReaction(message.id, person.id, reaction!);
    }
    return message;
  }

  void _crewChat(int since) {
    DateTime july(int day, int hour, int minute) =>
        centralAt(CalendarDay(2026, 7, day), hour, minute);
    final room = crewKey;
    for (var i = 0; i < 60; i++) {
      _say(
        room,
        i.isEven ? alex : morgan,
        july(10, 8, 0).add(Duration(minutes: 10 * i)),
        'Before the lake $i',
      );
    }
    _say(
      room,
      sam,
      july(18, 8, 40),
      'Heading to the lake now. Save me a chair.',
      id: 'm4',
      reaction: ChatReaction.like,
      reacted: 4,
    );
    _say(
      room,
      jordan,
      july(18, 8, 52),
      'Third dock. Look for the orange umbrella.',
    );
    _say(room, morgan, july(18, 18, 15), 'Home. Sunburned. Happy.');
    _say(room, casey, july(19, 9, 3), lakeDayWords, id: 'm3');
    _say(
      room,
      riley,
      july(19, 9, 10),
      'Aloe is on the porch if anyone wants it.',
    );
    _say(room, alex, july(19, 9, 31), 'Same time next year?');
    _say(
      room,
      sam,
      july(19, 9, 40),
      'Same dock too.',
      reaction: ChatReaction.love,
      reacted: 5,
    );
    _say(room, taylor, july(19, 11, 2), 'Did I leave my hat in someone’s car?');
    for (var i = 0; i < since; i++) {
      _say(
        room,
        i.isEven ? jordan : riley,
        july(20, 8, 0).add(Duration(minutes: 30 * i)),
        'Since the lake $i',
      );
    }
    DateTime tuesday(int minute) =>
        centralAt(const CalendarDay(2026, 11, 24), 19, minute);
    DateTime today(int hour, int minute) =>
        centralAt(const CalendarDay(2026, 11, 28), hour, minute);
    _say(room, casey, tuesday(14), 'Anyone watching the game Sunday?');
    _say(room, alex, tuesday(20), 'Only if there are wings.');
    _say(
      room,
      sam,
      tuesday(31),
      'I’ll host if people want.',
      reaction: ChatReaction.love,
      reacted: 3,
    );
    _say(room, riley, today(12, 22), todayWords, id: 'm1');
    _say(
      room,
      morgan,
      today(12, 40),
      'I’m in for that.',
      reaction: ChatReaction.like,
      reacted: 2,
    );
    _say(room, jordan, today(12, 41), 'I’ll bring the pie.');
    chat.readAt[room] = today(12, 41);
  }

  void _plungeChat() {
    DateTime at(int day, int hour, int minute) =>
        centralAt(CalendarDay(2026, 11, day), hour, minute);
    _say(
      plunge,
      riley,
      at(23, 18, 2),
      'Doors, well, dock opens at 9 AM on the first.',
    );
    _say(
      plunge,
      sam,
      at(23, 18, 10),
      'I’ll bring coffee.',
      reaction: ChatReaction.love,
      reacted: 3,
    );
    _say(plunge, taylor, at(24, 8, 15), plungeWords, id: 'm2');
    _say(
      plunge,
      jordan,
      at(24, 8, 20),
      'Coward.',
      reaction: ChatReaction.haha,
      reacted: 4,
      samToo: false,
    );
    _say(plunge, taylor, at(24, 8, 21), 'Dry coward.');
    chat.readAt[plunge] = at(24, 9, 0);
  }

  /// Opens the app, then the crew chat from its card on the Crew tab.
  Future<void> openCrewChatFromCrew(WidgetTester tester) async {
    await pump(tester);
    await tester.tap(tabBarLabel(strings.tabCrew));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CrewChatCard));
    await tester.pumpAndSettle();
  }

  /// Opens the app, then the crew chat over Home.
  Future<void> openCrewChat(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    await pump(tester, phone: phone, textScale: textScale);
    GoRouter.of(
      tester.element(find.byType(HomeScreen)),
    ).push(AppRoutes.crewChatOn(AppRoutes.home, groupId)).ignore();
    await tester.pumpAndSettle();
  }

  /// Opens search from the Events tab, or from the crew chat, and types
  /// "lake".
  Future<void> findLake(
    WidgetTester tester, {
    bool fromCrewChat = false,
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    if (fromCrewChat) {
      await openCrewChat(tester, phone: phone, textScale: textScale);
      await tester.tap(glass);
      await tester.pumpAndSettle();
    } else {
      await openSearch(tester, phone: phone, textScale: textScale);
    }
    await typeSearch(tester, 'lake');
  }
}

/// The result whose words are [body], on the search page. The words are
/// marked up, so it is found by what they come to.
Finder resultOf(String body) => find.descendant(
  of: searchPage,
  matching: find.byWidgetPredicate(
    (widget) => widget is MarkedText && widget.text == body,
  ),
);

/// Taps the result whose words are [body] and lets its chat land.
Future<void> openResult(WidgetTester tester, String body) async {
  await tester.ensureVisible(resultOf(body));
  await tester.pumpAndSettle();
  await tester.tap(resultOf(body));
  await tester.pumpAndSettle();
}

/// The chat on top.
final Finder topChat = find.byType(ChatScreen).last;

Finder inTopChat(Finder finder) =>
    find.descendant(of: topChat, matching: finder);

/// The bubble saying [body] in the chat on top.
Finder bubbleOf(String body) => inTopChat(
  find.ancestor(of: find.text(body), matching: find.byType(ChatJumpGlow)),
);

/// How bright the ring round the bubble saying [body] is, by its spread.
double glowOf(WidgetTester tester, String body) {
  final box = tester
      .widgetList<DecoratedBox>(
        find.descendant(
          of: bubbleOf(body),
          matching: find.byType(DecoratedBox),
        ),
      )
      .first;
  final shadows = (box.decoration as BoxDecoration).boxShadow;
  return shadows?.first.spreadRadius ?? 0;
}

/// The round arrow to the newest messages, while it shows.
final Finder toNewest = find.descendant(
  of: find.byType(ChatToNewestButton),
  matching: find.bySemanticsLabel(strings.searchToNewest),
);

/// What [room]'s thread holds now.
ChatThreadState threadOf(WidgetTester tester, ChatRoom room) =>
    ProviderScope.containerOf(
      tester.element(topChat),
    ).read(chatThreadProvider(room));
