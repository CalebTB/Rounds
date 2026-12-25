// The bell's crew chat row (V2CrewChatBell; Chat piece 2, Builds 8, Done
// when 6): "Jordan and 2 others wrote in the crew chat." with the group's
// name and the time; tapping it switches to that group if needed and
// opens its crew chat over the tab bar. A kind this build doesn't know is
// still left out.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_row.dart';
import 'package:rounds/features/inbox/inbox_row_reader.dart';
import 'package:rounds/features/inbox/inbox_words.dart';

import '../../support/app_harness.dart';
import '../chat/crew_chat_kit.dart';
import '../../support/fake_time_zone.dart';
import '../../support/router_path.dart';
import 'inbox_test_kit.dart';

/// Jordan's crew chat row for [groupId], three people having written, at
/// 12:41 PM.
InboxItem crewRow(String groupId, String groupName, {int senders = 3}) =>
    InboxItem(
      id: 'row-crew-$groupId',
      kind: PushKind.crewMessage,
      actorId: jordan.id,
      actorName: jordan.firstName,
      title: '',
      senderCount: senders,
      groupId: groupId,
      groupName: groupName,
      createdAt: fivePmInCentral.subtract(
        const Duration(hours: 4, minutes: 19),
      ),
    );

ProviderContainer containerOf(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(AppTabBar, skipOffstage: false).first),
);

/// The row's sentence.
String sentenceOf(WidgetTester tester) => tester
    .widget<RichText>(
      find.descendant(
        of: onInbox(find.byType(InboxRow)).first,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is RichText && widget.text.toPlainText().contains('wrote'),
        ),
      ),
    )
    .text
    .toPlainText();

void main() {
  group('the row as the server writes it', () {
    Map<String, Object?> row({
      Object? groupId = 'g1',
      Object? groups = const {'name': 'The Usuals'},
    }) => {
      'id': 'n1',
      'kind': 'crew_message',
      'event_id': null,
      'actor_id': 'jordan',
      'data': {
        'group_name': 'The Usuals',
        'actor_name': 'Jordan',
        'message_count': 4,
        'sender_ids': ['jordan', 'priya', 'dana'],
      },
      'created_at': '2026-11-28T18:41:00Z',
      'group_id': groupId,
      'groups': groups,
    };

    test('reads as the group\'s, counting the other senders, and opens '
        'its crew chat over Home', () {
      final item = InboxRowReader.read(row())!;
      expect(item.kind, PushKind.crewMessage);
      expect(item.eventId, isNull);
      expect(item.groupId, 'g1');
      expect(item.groupName, 'The Usuals');
      expect(item.senderCount, 3);
      expect(item.asks, isNull);
      expect(
        strings.inboxSentenceText(
          item,
          FakeTimeZone.central,
          twentyFourHour: false,
        ),
        'Jordan and 2 others wrote in the crew chat.',
      );
      expect(item.target.location, AppRoutes.crewChatOn(AppRoutes.home, 'g1'));
      expect(item.target.groupId, 'g1');
    });

    test('takes the group\'s name from the row when the join has none', () {
      final item = InboxRowReader.read(row(groups: null))!;
      expect(item.groupName, 'The Usuals');
    });

    test('a crew row with no group is left out', () {
      expect(InboxRowReader.read(row(groupId: null)), isNull);
    });

    test('a kind this build doesn\'t know is still left out', () {
      expect(
        InboxRowReader.read({...row(), 'kind': 'headcount_answered'}),
        isNull,
      );
    });
  });

  testWidgets('the row: Jordan\'s face, "Jordan and 2 others wrote in the '
      'crew chat.", the group\'s name and the time, and no button', (
    tester,
  ) async {
    final world = InboxWorld();
    world.inbox.items.add(crewRow(world.groupId, 'The Usuals'));
    await world.pump(tester);
    await openInbox(tester);

    final row = onInbox(find.byType(InboxRow));
    expect(sentenceOf(tester), 'Jordan and 2 others wrote in the crew chat.');
    expect(sentenceOf(tester), strings.inboxCrewMessage(2, 'Jordan'));
    expect(
      tester
          .widget<AppAvatar>(
            find.descendant(of: row, matching: find.byType(AppAvatar)),
          )
          .name,
      'Jordan',
    );
    expect(
      find.descendant(
        of: row,
        matching: find.text(
          strings.inboxGroupAndWhen('The Usuals', '12:41 PM'),
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.byType(AppButton)),
      findsNothing,
    );
  });

  testWidgets('one sender reads alone', (tester) async {
    final world = InboxWorld();
    world.inbox.items.add(crewRow(world.groupId, 'The Usuals', senders: 1));
    await world.pump(tester);
    await openInbox(tester);
    expect(sentenceOf(tester), 'Jordan wrote in the crew chat.');
  });

  testWidgets('a tap opens the crew chat over the tab bar; back returns to '
      'the list', (tester) async {
    final world = InboxWorld();
    world.inbox.items.add(crewRow(world.groupId, 'The Usuals'));
    await world.pump(tester);
    await openInbox(tester);

    await tester.tap(onInbox(find.byType(InboxRow)));
    // The crew chat is empty, and its faces drift on.
    await settleFor(tester);
    expect(
      routerPath(tester),
      AppRoutes.crewChatOn(AppRoutes.home, world.groupId),
    );
    expect(
      tester.widget<ChatScreen>(find.byType(ChatScreen)).room,
      ChatRoom.group(world.groupId),
    );
    expect(find.byType(AppTabBar).hitTestable(), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(ChatScreen),
        matching: find.bySemanticsLabel(strings.topBarBack(strings.tabCrew)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsNothing);
    expect(onInbox(find.byType(InboxRow)).hitTestable(), findsOneWidget);
  });

  testWidgets('a row about another group\'s crew chat switches to that group '
      'and opens its crew chat', (tester) async {
    final world = InboxWorld();
    final bookClub = world.crew.addGroup(
      name: 'Book Club',
      members: [alex.id, sam.id, jordan.id],
    );
    world.inbox.items.add(crewRow(bookClub, 'Book Club'));
    await world.pump(tester);
    await openInbox(tester);
    expect(containerOf(tester).read(currentGroupIdProvider), world.groupId);

    await tester.tap(onInbox(find.byType(InboxRow)));
    // The crew chat is empty, and its faces drift on.
    await settleFor(tester);

    expect(containerOf(tester).read(currentGroupIdProvider), bookClub);
    expect(routerPath(tester), AppRoutes.crewChatOn(AppRoutes.home, bookClub));
    expect(
      tester.widget<ChatScreen>(find.byType(ChatScreen)).room,
      ChatRoom.group(bookClub),
    );
    expect(
      find.descendant(
        of: find.byType(ChatScreen),
        matching: find.text('Book Club'),
      ),
      findsOneWidget,
    );
  });
}
