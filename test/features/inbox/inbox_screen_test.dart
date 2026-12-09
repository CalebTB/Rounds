// Notifications (MvpInbox, MvpInboxEmpty; build notes, set 8): the bell on
// Home opens it inside the Home tab, back reads Home; opening it marks the
// list seen once and splits it into New and Earlier by the time it was
// seen before, and the bell's dot clears; Reply only on rows still waiting
// on you, the first coral; every row and its Reply opens what it is about;
// faces by join order, someone who left on lavender, a reminder's calendar;
// and its empty, loading, couldn't load and offline states.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/widgets/new_dot.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/inbox/inbox_failure.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_row.dart';
import 'package:rounds/features/inbox/inbox_screen.dart';
import 'package:rounds/features/inbox/inbox_skeleton.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';
import 'inbox_test_kit.dart';

/// The headings over the parts, top to bottom.
List<String> headings(WidgetTester tester) => [
  for (final group in tester.widgetList<AppListGroup>(
    onInbox(find.byType(AppListGroup)),
  ))
    group.label!,
];

/// Each part's rows, as their sentences read.
List<List<String>> parts(WidgetTester tester) => [
  for (final group in tester.widgetList<AppListGroup>(
    onInbox(find.byType(AppListGroup)),
  ))
    [
      for (final row in group.children.cast<InboxRow>())
        '${row.sentence.before}${row.sentence.name ?? ''}'
            '${row.sentence.after}',
    ],
];

/// The row whose sentence holds [words].
InboxRow rowSaying(WidgetTester tester, String words) => tester
    .widgetList<InboxRow>(onInbox(find.byType(InboxRow)))
    .singleWhere(
      (row) =>
          '${row.sentence.before}${row.sentence.name ?? ''}${row.sentence.after}'
              .contains(words),
    );

/// Back from the page a row opened.
Future<void> back(WidgetTester tester) async {
  GoRouter.of(tester.element(find.byType(AppTabBar))).pop();
  await tester.pumpAndSettle();
}

/// The Reply buttons, top to bottom.
List<AppButton> replies(WidgetTester tester) => tester
    .widgetList<AppButton>(
      onInbox(find.widgetWithText(AppButton, strings.inboxReply)),
    )
    .toList();

final invite = inboxRow(id: 'invite', ago: const Duration(minutes: 20));
final moved = inboxRow(
  id: 'moved',
  kind: PushKind.eventChanged,
  eventId: 'friendsgiving',
  title: 'Friendsgiving',
  changed: {},
  ago: const Duration(days: 1),
);
final nudge = inboxRow(
  id: 'nudge',
  kind: PushKind.santaNudge,
  eventId: 'swap',
  title: 'Gift swap',
  actor: sam,
  ago: const Duration(days: 2),
);

void main() {
  setUpAll(loadRoboto);

  testWidgets('the bell opens Notifications inside Home, keeping the tab '
      'bar; back reads Home and goes back', (tester) async {
    final world = InboxWorld(items: [invite]);
    await world.pump(tester);

    await tester.tap(bell);
    await tester.pumpAndSettle();

    expect(routerPath(tester), AppRoutes.notifications);
    expect(onInbox(find.text(strings.inboxTitle)), findsOneWidget);
    expect(find.byType(AppTabBar), findsOneWidget);
    expect(
      onInbox(
        find.descendant(
          of: find.byType(TopBarBack),
          matching: find.text(strings.tabHome),
        ),
      ),
      findsOneWidget,
    );

    await tester.tap(onInbox(find.byType(TopBarBack)));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.home);
    expect(find.byType(InboxScreen), findsNothing);
  });

  testWidgets('opening it marks the list seen once, splits it by the time '
      'seen before, and the bell\'s dot clears', (tester) async {
    final world = InboxWorld(items: [invite, moved, nudge]);
    // Last opened 30 hours ago: the invite and the moved row came since,
    // the nudge (2 days old) before.
    world.inbox.seenAt = fivePmInCentral.subtract(const Duration(hours: 30));
    await world.pump(tester);
    expect(bellButton(tester).showDot, isTrue);
    expect(bellButton(tester).semanticLabel, strings.inboxBellNew(2));

    await tester.tap(bell);
    await tester.pumpAndSettle();

    expect(world.inbox.marks, 1);
    expect(headings(tester), [
      strings.inboxSectionNew,
      strings.inboxSectionEarlier,
    ]);
    expect(parts(tester), [
      [
        'Jordan invited you to Holiday party, Sat, Dec 12.',
        'Jordan changed Friendsgiving.',
      ],
      ['Sam nudged you to answer the Secret Santa for Gift swap.'],
    ]);
    expect(
      tester
          .widgetList<InboxRow>(onInbox(find.byType(InboxRow)))
          .map((row) => row.isNew),
      [true, true, false],
    );
    expect(onInbox(find.byType(NewDot)), findsNWidgets(2));
    expect(
      onInbox(find.bySemanticsLabel(RegExp('^${strings.inboxNewDot}\\n'))),
      findsNWidgets(2),
      reason: 'a New row is heard as New first',
    );
    expect(onInbox(find.text('20 minutes ago')), findsOneWidget);
    expect(onInbox(find.text('Yesterday')), findsOneWidget);
    expect(onInbox(find.text('Thursday')), findsOneWidget);

    // Back on Home the dot has gone, with no mark-all-read.
    await tester.tap(onInbox(find.byType(TopBarBack)));
    await tester.pumpAndSettle();
    expect(bellButton(tester).showDot, isFalse);
    expect(bellButton(tester).semanticLabel, strings.inboxBell);

    // Opening it again, everything is Earlier.
    await tester.tap(bell);
    await tester.pumpAndSettle();
    expect(world.inbox.marks, 2);
    expect(headings(tester), [strings.inboxSectionEarlier]);
  });

  testWidgets('never opened, every row is New', (tester) async {
    final world = InboxWorld(items: [invite, nudge]);
    await world.pump(tester);
    await openInbox(tester);
    expect(headings(tester), [strings.inboxSectionNew]);
  });

  testWidgets('a pull down keeps the split it opened with; what came since '
      'is New', (tester) async {
    final world = InboxWorld(items: [moved]);
    world.inbox.seenAt = fivePmInCentral.subtract(const Duration(hours: 1));
    await world.pump(tester);
    await openInbox(tester);
    expect(headings(tester), [strings.inboxSectionEarlier]);

    world.inbox.items.add(invite);
    await tester.fling(
      onInbox(find.text(strings.inboxTitle)),
      const Offset(0, 500),
      1000,
    );
    await tester.pumpAndSettle();

    expect(world.inbox.marks, 2);
    expect(headings(tester), [
      strings.inboxSectionNew,
      strings.inboxSectionEarlier,
    ]);
    expect(parts(tester).first, [
      'Jordan invited you to Holiday party, Sat, Dec 12.',
    ]);
  });

  testWidgets('Reply only on rows still waiting on you; the first is coral, '
      'the rest fill', (tester) async {
    final answered = inboxRow(
      id: 'answered',
      eventId: 'answered-party',
      title: 'Brunch',
      ago: const Duration(hours: 1),
    );
    final rsvpNudge = inboxRow(
      id: 'rsvp-nudge',
      kind: PushKind.rsvpNudge,
      eventId: 'friendsgiving',
      title: 'Friendsgiving',
      ago: const Duration(hours: 3),
    );
    final reminder = inboxRow(
      id: 'reminder',
      kind: PushKind.reminder,
      noActor: true,
      lead: ReminderLead.day,
      ago: const Duration(hours: 5),
    );
    final world = InboxWorld(
      items: [invite, answered, rsvpNudge, reminder, nudge],
    );
    world.inbox.waitingRsvp.addAll({'holiday-party', 'friendsgiving'});
    world.inbox.waitingSanta.add('swap');
    await world.pump(tester);
    await openInbox(tester);

    expect(replies(tester), hasLength(3));
    expect(replies(tester).map((button) => button.tone), [
      AppButtonTone.accent,
      AppButtonTone.secondary,
      AppButtonTone.secondary,
    ]);
    expect(rowSaying(tester, 'Holiday party, Sat').action, strings.inboxReply);
    expect(rowSaying(tester, 'Brunch').action, isNull);
    expect(rowSaying(tester, 'nudged you to reply').action, strings.inboxReply);
    expect(rowSaying(tester, 'a day away').action, isNull);
    expect(rowSaying(tester, 'Gift swap').action, strings.inboxReply);
    expect(replies(tester).first.size, AppButtonSize.small);
  });

  testWidgets('every row opens what it is about inside Home, and so does '
      'its Reply', (tester) async {
    final world = InboxWorld(items: [invite, moved, nudge]);
    world.inbox.waitingSanta.add('swap');
    await world.pump(tester);
    await openInbox(tester);

    await tester.tap(onInbox(find.textContaining('Friendsgiving')));
    await tester.pumpAndSettle();
    expect(
      routerPath(tester),
      AppRoutes.eventOn(AppRoutes.home, 'friendsgiving'),
    );
    expect(find.byType(AppTabBar), findsOneWidget);

    await back(tester);
    await tester.tap(onInbox(find.textContaining('Holiday party')));
    await tester.pumpAndSettle();
    expect(
      routerPath(tester),
      AppRoutes.eventOn(AppRoutes.home, 'holiday-party'),
    );

    await back(tester);
    // A Secret Santa nudge is answered under the event page's RSVP, so its
    // Reply opens the event (Sprint 16.6, decision 10).
    await tester.tap(onInbox(find.text(strings.inboxReply)));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.eventOn(AppRoutes.home, 'swap'));
  });

  testWidgets('faces in each person\'s own colour; someone who left on '
      'lavender with their name; a reminder has the calendar', (tester) async {
    final gone = InboxItem(
      id: 'gone',
      kind: PushKind.eventCancelled,
      eventId: 'picnic',
      actorId: 'someone-who-left',
      actorName: 'Quinn',
      title: 'Picnic',
      start: holidayParty,
      createdAt: fivePmInCentral.subtract(const Duration(hours: 6)),
    );
    final reminder = inboxRow(
      kind: PushKind.reminder,
      noActor: true,
      lead: ReminderLead.week,
    );
    final world = InboxWorld(items: [invite, nudge, gone, reminder]);
    await world.pump(tester);
    await openInbox(tester);

    final faces = {
      for (final avatar in tester.widgetList<AppAvatar>(
        onInbox(find.byType(AppAvatar)),
      ))
        avatar.name: avatar.color,
    };
    expect(faces, {
      'Sam': AvatarColor.forPerson(sam.id),
      'Jordan': AvatarColor.forPerson(jordan.id),
      'Quinn': AvatarColor.lavender,
    });
    expect(onInbox(find.byType(AppRowIcon)), findsOneWidget);
    expect(
      tester.widget<AppRowIcon>(onInbox(find.byType(AppRowIcon))).icon,
      AppIcons.calendar,
    );
  });

  testWidgets('with nothing in it: "Nothing new", its line and the quiet '
      'mark (MvpInboxEmpty)', (tester) async {
    final world = InboxWorld();
    await world.pump(tester);
    await openInbox(tester);

    expect(onInbox(find.text(strings.inboxTitle)), findsOneWidget);
    expect(onInbox(find.text(strings.inboxEmptyTitle)), findsOneWidget);
    expect(onInbox(find.text(strings.inboxEmptyMessage)), findsOneWidget);
    expect(onInbox(find.byType(CirclesMark)), findsOneWidget);
    expect(onInbox(find.byType(AppListGroup)), findsNothing);
  });

  testWidgets('its first load shows the skeleton after the quiet wait, then '
      'the list', (tester) async {
    final world = InboxWorld(items: [invite]);
    await world.pump(tester);
    final hold = world.inbox.hold = Completer<void>();
    await openInbox(tester, settle: false);
    await tester.pump(const Duration(seconds: 1));

    expect(onInbox(find.byType(InboxSkeleton)), findsOneWidget);
    expect(
      onInbox(find.bySemanticsLabel(strings.inboxLoadingLabel)),
      findsOneWidget,
    );

    hold.complete();
    world.inbox.hold = null;
    await tester.pumpAndSettle();
    expect(onInbox(find.byType(InboxSkeleton)), findsNothing);
    expect(onInbox(find.byType(InboxRow)), findsOneWidget);
  });

  testWidgets('offline, the first load can\'t load and says so; Try again '
      'loads it', (tester) async {
    final world = InboxWorld(items: [invite]);
    await world.pump(tester);
    world.inbox.failure = const InboxFailure(InboxProblem.unreachable);
    await openInbox(tester);

    expect(onInbox(find.text(strings.inboxLoadFailedTitle)), findsOneWidget);
    expect(onInbox(find.text(strings.inboxLoadFailedMessage)), findsOneWidget);
    expect(onInbox(find.byType(InboxRow)), findsNothing);

    world.inbox.failure = null;
    await tester.tap(onInbox(find.text(strings.errorStateTryAgain)));
    await tester.pumpAndSettle();
    expect(onInbox(find.byType(InboxRow)), findsOneWidget);
    expect(headings(tester), [strings.inboxSectionNew]);
  });

  testWidgets('a first load still running after 10 seconds gives up with '
      'Try again', (tester) async {
    final world = InboxWorld(items: [invite]);
    await world.pump(tester);
    final hold = world.inbox.hold = Completer<void>();
    await openInbox(tester, settle: false);
    await tester.pump(const Duration(seconds: 11));

    expect(onInbox(find.text(strings.inboxLoadFailedTitle)), findsOneWidget);
    hold.complete();
    world.inbox.hold = null;
    await tester.pumpAndSettle();
    expect(onInbox(find.byType(InboxRow)), findsOneWidget);
  });

  testWidgets('a pull down offline keeps the list and says so', (tester) async {
    final world = InboxWorld(items: [invite]);
    await world.pump(tester);
    await openInbox(tester);

    world.inbox.failure = const InboxFailure(InboxProblem.unreachable);
    await tester.fling(
      onInbox(find.text(strings.inboxTitle)),
      const Offset(0, 500),
      1000,
    );
    await tester.pumpAndSettle();

    expect(onInbox(find.byType(InboxRow)), findsOneWidget);
    expect(find.text(strings.refreshFailed), findsOneWidget);
  });

  testWidgets('a push that arrives while it shows reads the list again', (
    tester,
  ) async {
    final world = InboxWorld(items: [moved]);
    await world.pump(tester);
    await openInbox(tester);
    expect(onInbox(find.byType(InboxRow)), findsOneWidget);

    world.inbox.items.add(invite);
    world.pushes.arrive(invite.target, notificationId: invite.id);
    await tester.pumpAndSettle();

    expect(onInbox(find.byType(InboxRow)), findsNWidgets(2));
  });
}
