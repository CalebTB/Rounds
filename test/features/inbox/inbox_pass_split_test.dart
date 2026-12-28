// The split of a Rounds+ pass in the bell and as a push (plus-3 Part M): how
// its row is read, what it says, Pay while you still owe the buyer, and
// both opening Settle up with them inside Home.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_row.dart';
import 'package:rounds/features/inbox/inbox_row_reader.dart';
import 'package:rounds/features/inbox/inbox_screen.dart';
import 'package:rounds/features/inbox/inbox_words.dart';

import '../../board_shots/board_world.dart' show BoardWorld;
import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';
import '../money/pass_cost_kit.dart';
import 'inbox_test_kit.dart';

const says = r'Sam split Rounds+ among 7 of you. Your share is $3.57.';

/// The row as the server writes it (`split_pass_cost`).
Map<String, dynamic> serverRow([Map<String, Object?> data = const {}]) => {
  'id': 'split',
  'kind': 'pass_split',
  'event_id': null,
  'actor_id': sam.id,
  'group_id': 'usuals',
  'groups': {'name': 'The Usuals'},
  'data': {
    'actor_name': 'Sam',
    'group_name': 'The Usuals',
    'expense_id': passCostId,
    'amount_cents': 2499,
    'people_count': 7,
    'share_cents': 357,
    ...data,
  },
  'created_at': '2027-01-11T17:58:00Z',
};

void main() {
  test('its row is read, and says who split it, among how many and your '
      'share', () {
    final item = InboxRowReader.read(serverRow())!;
    expect(item.kind, PushKind.passSplit);
    expect(item.eventId, isNull);
    expect(item.shareCents, 357);
    expect(item.peopleCount, 7);
    expect(item.groupName, 'The Usuals');
    expect(item.asks, InboxAsk.pay);
    expect(strings.inboxSentenceText(item, zone, twentyFourHour: false), says);
    expect(
      strings.inboxSentence(item, zone, twentyFourHour: false).name,
      'Sam',
    );
  });

  test('missing your share or how many, it is left out', () {
    for (final data in [
      {'share_cents': null},
      {'people_count': null},
      {'people_count': 0},
    ]) {
      expect(InboxRowReader.read(serverRow(data)), isNull, reason: '$data');
    }
  });

  test('two rows with different counts differ', () {
    expect(
      InboxRowReader.read(serverRow()),
      isNot(InboxRowReader.read(serverRow({'people_count': 6}))),
    );
  });

  test('its push rings the bell, and opens Settle up with the buyer in its '
      'group, or Money when they aren\'t named', () {
    expect(PushKind.passSplit.needsYou, isTrue);
    expect(PushKind.passSplit.aboutEvent, isFalse);
    Map<String, Object?> data({String? actor}) => {
      PushTarget.kindKey: 'pass_split',
      PushTarget.notificationIdKey: 'split',
      PushTarget.groupIdKey: 'usuals',
      PushTarget.expenseIdKey: passCostId,
      PushTarget.actorIdKey: ?actor,
    };
    final target = PushTarget.fromData(data(actor: sam.id))!;
    expect(target, InboxRowReader.read(serverRow())!.target);
    expect(target.groupId, 'usuals');
    expect(target.location, AppRoutes.settleOn(AppRoutes.home, sam.id));
    expect(target.opensTab, isFalse);

    final unnamed = PushTarget.fromData(data())!;
    expect(unnamed.location, AppRoutes.money);
    expect(unnamed.opensTab, isTrue);
  });

  Future<BoardWorld> openBell(
    WidgetTester tester, {
    bool paidUp = false,
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    final world = passCostWorld(me: alex, paid: [if (paidUp) alex]);
    world.inbox.items.add(passSplitRow(world));
    await world.pump(tester, phone: phone, textScale: textScale);
    await openInbox(tester);
    return world;
  }

  final pay = find.widgetWithText(AppButton, strings.inboxPay);

  testWidgets('Pay opens Settle up with the buyer', (tester) async {
    await openBell(tester);
    expect(onInbox(find.byType(InboxRow)), findsOneWidget);
    await tester.tap(onInbox(pay).first);
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.settleOn(AppRoutes.home, sam.id));
    expect(find.text('Rounds+ for The Usuals'), findsOneWidget);
  });

  testWidgets('once your share is paid there is no Pay', (tester) async {
    await openBell(tester, paidUp: true);
    expect(onInbox(find.byType(InboxRow)), findsOneWidget);
    expect(onInbox(pay), findsNothing);
  });

  group('sizes', () {
    setUpAll(loadRoboto);
    for (final scale in phoneTextScales) {
      testWidgets('the row is whole on the smallest phone at ${scale}x', (
        tester,
      ) async {
        await openBell(tester, phone: smallestPhone, textScale: scale);
        await expectReachable(
          tester,
          onInbox(find.byType(InboxRow)),
          tappable: false,
        );
        await expectReachable(tester, onInbox(pay).first, whole: true);
        expectNoBrokenWords(tester, within: find.byType(InboxScreen));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
