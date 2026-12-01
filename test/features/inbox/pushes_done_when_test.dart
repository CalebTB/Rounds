// Done when, for the bell's list:
//   "A phone set to Eastern gets the reminder for an 8 PM Central event
//   reading 9 PM." The list's row, on the screen, on an Eastern phone. The
//   push's own words are the server's (send-push's words_test.ts, and
//   reminders_test.sql for the moment it carries).
//   "With pushes turned off on the phone, the bell's list still fills." The
//   app on a phone with notifications blocked and no push service at all:
//   the server's rows still reach the list and the bell. That the server
//   writes them with pushes off is notifications_test.sql's.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_row.dart';

import '../../support/app_harness.dart';
import '../../support/fake_pushes.dart';
import '../../support/fake_time_zone.dart';
import '../../support/real_font.dart';
import 'inbox_test_kit.dart';

/// Each row's sentence as it reads.
List<String> sentences(WidgetTester tester) => [
  for (final row in tester.widgetList<InboxRow>(onInbox(find.byType(InboxRow))))
    '${row.sentence.before}${row.sentence.name ?? ''}${row.sentence.after}',
];

InboxItem reminderRow() => inboxRow(
  id: 'reminder',
  kind: PushKind.reminder,
  noActor: true,
  lead: ReminderLead.hours,
  title: 'Friendsgiving',
  start: holidayParty,
  ago: const Duration(minutes: 5),
);

void main() {
  setUpAll(loadRoboto);

  testWidgets('Done when: a phone set to Eastern reads the reminder for an '
      '8 PM Central event as 9 PM, in the list', (tester) async {
    final world = InboxWorld(items: [reminderRow()]);
    await world.pump(tester, timeZone: FakeTimeZone.eastern);
    await openInbox(tester);

    final said = sentences(tester).single;
    expect(said, contains('9 PM'));
    expect(said, isNot(contains('8 PM')));
  });

  testWidgets('the same reminder reads 8 PM on a phone set to Central', (
    tester,
  ) async {
    final world = InboxWorld(items: [reminderRow()]);
    await world.pump(tester);
    await openInbox(tester);

    final said = sentences(tester).single;
    expect(said, contains('8 PM'));
    expect(said, isNot(contains('9 PM')));
  });

  testWidgets("Done when: with pushes turned off on the phone, the bell's "
      'list still fills', (tester) async {
    final world = InboxWorld(items: [reminderRow()]);
    final permission = FakePushPermission(state: PushPermissionState.blocked);
    final devices = FakeDeviceRepository();
    // No pushMessages: the app runs on NoPushMessages, as with no push
    // service, and the phone's permission is off.
    await pumpApp(
      tester,
      auth: world.auth,
      crew: world.crew,
      events: world.events,
      inbox: world.inbox,
      clock: world.clock,
      timeZone: zone,
      pushPermission: permission,
      devices: devices,
    );

    // The phone was never registered and never asked.
    expect(devices.registers, isEmpty);
    expect(permission.requests, 0);

    // The bell still shows what the server wrote, and the list lists it.
    expect(bellButton(tester).showDot, isTrue);
    await openInbox(tester);
    expect(sentences(tester), hasLength(1));
    expect(sentences(tester).single, contains('Friendsgiving'));
  });
}
