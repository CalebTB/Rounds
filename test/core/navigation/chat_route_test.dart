// Sprint 9's contract for chat's place in the app: Event chat opens under
// Home or Events (`AppRoutes.chatOn`) but covers the tab bar ("The tab bar
// is hidden"), and going back shows the tab as it was. A chat push and
// its bell row open it; the row reads one line per chat.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_row_reader.dart';
import 'package:rounds/features/inbox/inbox_words.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_time_zone.dart';

void main() {
  for (final (tab, root, screen) in [
    ('Home', AppRoutes.home, HomeScreen),
    ('Events', AppRoutes.events, EventsScreen),
  ]) {
    testWidgets('on $tab, chat covers the tab bar, and back shows the tab '
        'again', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(testPeople.first));
      if (root == AppRoutes.events) {
        await tester.tap(tabBarLabel(strings.tabEvents));
        await tester.pumpAndSettle();
      }
      final router = GoRouter.of(tester.element(find.byType(screen)));

      unawaited(router.push(AppRoutes.chatOn(root, 'e1')));
      await tester.pumpAndSettle();
      final chat = tester.widget<ChatScreen>(find.byType(ChatScreen));
      expect(chat.room, const ChatRoom.event('e1'));
      expect(find.byType(AppTabBar).hitTestable(), findsNothing);

      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(ChatScreen), findsNothing);
      expect(find.byType(screen).hitTestable(), findsOneWidget);
      expect(find.byType(AppTabBar).hitTestable(), findsOneWidget);
    });
  }

  group('the bell row', () {
    setUpAll(() => initializeDateFormatting('en'));

    Map<String, Object?> row(Map<String, Object?> data) => {
      'id': 'n1',
      'kind': 'chat_message',
      'event_id': 'e1',
      'actor_id': testPeople[1].id,
      'data': data,
      'created_at': '2026-11-28T18:40:00Z',
    };

    test('counts the other senders, and opens the chat', () {
      final item = InboxRowReader.read(
        row({
          'title': 'Friendsgiving',
          'starts_at': '2026-11-28T23:00:00Z',
          'actor_name': 'Priya',
          'sender_ids': ['priya', 'jordan', 'dana'],
          'message_count': 4,
        }),
      )!;
      expect(item.kind, PushKind.chatMessage);
      expect(item.senderCount, 3);
      expect(
        strings.inboxSentenceText(
          item,
          FakeTimeZone.central,
          twentyFourHour: false,
        ),
        'Priya and 2 others wrote in the Friendsgiving chat.',
      );
      expect(item.target.location, AppRoutes.chatOn(AppRoutes.home, 'e1'));
    });

    test('a date poll\'s chat has no day, and still reads', () {
      final item = InboxRowReader.read(
        row({
          'title': 'Game night',
          'actor_name': 'Jordan',
          'sender_ids': ['jordan'],
          'message_count': 1,
        }),
      );
      expect(item, isA<InboxItem>());
      expect(
        strings.inboxSentenceText(
          item!,
          FakeTimeZone.central,
          twentyFourHour: false,
        ),
        'Jordan wrote in the Game night chat.',
      );
    });
  });
}
