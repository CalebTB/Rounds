// Sprint 6 · Notifications: the bell's list, full and empty, and the
// Allow notifications screen at the end of setup. Sprint 16's list in
// three groups, each row with its group.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/inbox/inbox_item.dart';

import '../features/inbox/inbox_test_kit.dart' show openInbox;
import '../support/app_harness.dart';
import '../support/fake_auth.dart';
import '../support/fake_pushes.dart';
import '../support/fake_time_zone.dart';
import 'board_shot.dart';
import 'board_world.dart';

/// Sam's bell list: Morgan's invite to the Holiday party and Jordan's
/// Game night poll, both waiting on Sam, and the Friendsgiving chat, all
/// new; then Jordan moving Friendsgiving to 5 PM yesterday, Jordan's nudge
/// about the $18 for the cabin on Monday, and Casey paying back the pizza
/// last week. With [groups], each row names its group. With [crewChat],
/// Jordan and two others wrote in The Usuals' crew chat at 12:41 PM, a
/// minute after the Friendsgiving chat (Chat piece 2's V2CrewChatBell).
Future<void> openBoardInbox(
  WidgetTester tester, {
  bool groups = false,
  bool crewChat = false,
}) async {
  final world = BoardWorld(moreGroups: groups);
  final ids = world.ids!;
  final poll = world.addTabExtras();
  final now = world.clock.now().toUtc();
  String? usuals(String? other) => groups ? (other ?? 'The Usuals') : null;
  InboxItem row(
    String id,
    PushKind kind,
    TestPerson actor,
    Duration ago, {
    String? eventId,
    String title = '',
    EventStart? start,
    Set<InboxChange> changed = const {},
    int senderCount = 0,
    int? amountCents,
    InboxPaidBy? paidBy,
    String? group,
  }) => InboxItem(
    id: id,
    kind: kind,
    eventId: eventId,
    actorId: actor.id,
    actorName: actor.firstName,
    title: title,
    start: start,
    timeZone: 'America/Chicago',
    changed: changed,
    senderCount: senderCount,
    amountCents: amountCents,
    paidBy: paidBy,
    groupName: usuals(group),
    createdAt: now.subtract(ago),
  );
  StartsAt at(int month, int day, int hour) => StartsAt(
    FakeTimeZone.central.momentAt(
      CalendarDay(2026, month, day),
      ClockTime(hour, 0),
    ),
  );
  world.inbox.items.addAll([
    row(
      'invite',
      PushKind.eventNew,
      morgan,
      const Duration(hours: 2),
      eventId: ids.holiday,
      title: 'Holiday party',
      start: at(12, 12, 20),
    ),
    row(
      'poll',
      PushKind.pollNew,
      jordan,
      const Duration(hours: 3),
      eventId: poll,
      title: 'Game night',
      group: 'Work Friends',
    ),
    row(
      'chat',
      PushKind.chatMessage,
      riley,
      const Duration(hours: 4, minutes: 20),
      eventId: ids.friendsgiving,
      title: 'Friendsgiving',
      senderCount: 3,
    ),
    if (crewChat)
      InboxItem(
        id: 'crew',
        kind: PushKind.crewMessage,
        actorId: jordan.id,
        actorName: jordan.firstName,
        title: '',
        senderCount: 3,
        groupId: world.groupId,
        groupName: 'The Usuals',
        createdAt: now.subtract(const Duration(hours: 4, minutes: 19)),
      ),
    row(
      'moved',
      PushKind.eventChanged,
      jordan,
      const Duration(days: 1),
      eventId: ids.friendsgiving,
      title: 'Friendsgiving',
      start: at(11, 28, 17),
      changed: const {InboxChange.time},
    ),
    row(
      'nudge',
      PushKind.balanceNudge,
      jordan,
      const Duration(days: 5),
      amountCents: 1800,
    ),
    row(
      'paid',
      PushKind.balancePaid,
      casey,
      const Duration(days: 8),
      amountCents: 1200,
      paidBy: InboxPaidBy.debtor,
    ),
  ]);
  world.inbox.seenAt = now.subtract(const Duration(hours: 6));
  world.inbox.waitingRsvp.add(ids.holiday);
  world.inbox.waitingPoll.add(poll);
  await world.pump(tester, withGroups: groups);
  await openInbox(tester);
}

final sprint06InboxShots = [
  BoardShot(board: 'MvpInbox', dark: 'DarkInbox', open: openBoardInbox),
  BoardShot(
    board: 'MvpInboxEmpty',
    dark: 'DarkInboxEmpty',
    open: (tester) async {
      await BoardWorld().pump(tester);
      await openInbox(tester);
    },
  ),
  BoardShot(
    board: 'MvpNotify',
    dark: 'DarkNotify',
    open: (tester) async {
      await pumpApp(
        tester,
        auth: FakeAuth.signedInAs(sam),
        pushPermission: FakePushPermission(state: PushPermissionState.askable),
        notifyAsk: FakeNotifyAskStore(wasAsked: false),
        pushMessages: FakePushMessages(),
        devices: FakeDeviceRepository(),
      );
    },
  ),
  BoardShot(
    board: 'V2Inbox',
    dark: 'DarkV2Inbox',
    open: (tester) => openBoardInbox(tester, groups: true),
  ),
];
