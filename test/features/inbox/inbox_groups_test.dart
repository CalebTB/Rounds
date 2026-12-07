// Notifications, several groups (V2Inbox, Sprint 16): one list for every
// group, each row's meta line starting with its group's name, and a row
// about another group switching to it, landing on what it is about.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/inbox/inbox_screen.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';
import 'inbox_test_kit.dart';

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(AppTabBar)));

void main() {
  setUpAll(loadRoboto);

  late InboxWorld world;
  late String bookClub;

  InboxWorld twoGroups() {
    final made = InboxWorld();
    bookClub = made.crew.addGroup(
      name: 'Book Club',
      members: [alex.id, sam.id],
    );
    made.inbox.items.addAll([
      inboxRow(
        title: 'Holiday party',
        groupId: made.groupId,
        groupName: 'The Usuals',
      ),
      inboxRow(
        title: 'Chapter nine',
        eventId: 'chapter-nine',
        actor: sam,
        ago: const Duration(hours: 3),
        groupId: bookClub,
        groupName: 'Book Club',
      ),
    ]);
    return made;
  }

  testWidgets('each row\'s meta line starts with its group', (tester) async {
    world = twoGroups();
    await world.pump(tester);
    await openInbox(tester);

    expect(
      onInbox(
        find.text(strings.inboxGroupAndWhen('The Usuals', '2 hours ago')),
      ),
      findsOneWidget,
    );
    expect(
      onInbox(find.text(strings.inboxGroupAndWhen('Book Club', '3 hours ago'))),
      findsOneWidget,
    );
  });

  testWidgets('a row about another group switches to it and opens what it '
      'is about', (tester) async {
    world = twoGroups();
    await world.pump(tester);
    await openInbox(tester);
    expect(containerOf(tester).read(currentGroupIdProvider), world.groupId);

    await tester.tap(onInbox(find.textContaining('Chapter nine')));
    await tester.pumpAndSettle();

    expect(containerOf(tester).read(currentGroupIdProvider), bookClub);
    expect(
      routerPath(tester),
      AppRoutes.eventOn(AppRoutes.home, 'chapter-nine'),
    );
    expect(find.byType(AppTabBar), findsOneWidget);
  });

  testWidgets('a row about the selected group opens without a switch', (
    tester,
  ) async {
    world = twoGroups();
    await world.pump(tester);
    await openInbox(tester);

    await tester.tap(onInbox(find.textContaining('Holiday party')));
    await tester.pumpAndSettle();

    expect(containerOf(tester).read(currentGroupIdProvider), world.groupId);
    expect(
      routerPath(tester),
      AppRoutes.eventOn(AppRoutes.home, 'holiday-party'),
    );
  });

  for (final phone in [smallestPhone, largestPhone]) {
    testWidgets('a long group name breaks no word on ${phone.name} at the '
        'largest text', (tester) async {
      world = InboxWorld();
      world.inbox.items.add(
        inboxRow(
          groupId: world.groupId,
          groupName: 'The Thursday Night Supper Club',
          actor: testPeople[1],
        ),
      );
      await world.pump(tester, phone: phone, textScale: largestTextScale);
      await openInbox(tester);

      expect(find.byType(InboxScreen), findsOneWidget);
      expectNoBrokenWords(tester, within: find.byType(InboxScreen));
      expect(tester.takeException(), isNull);
    });
  }
}
