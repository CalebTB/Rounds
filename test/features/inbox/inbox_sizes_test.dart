// Notifications and the bell hold on the smallest, an everyday and the
// largest phone, at 1x, 2x and 3.1x text (decision 28): the list with long
// names and titles and Reply on its rows, "Nothing new", its skeleton and
// its error state, and Home's top bar with the bell and its dot; a
// friend's birthday among the rows (Sprint 8). No word
// breaks, nothing is cut short, and each Reply can be reached and tapped.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/inbox/inbox_failure.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_row.dart';
import 'package:rounds/features/inbox/inbox_screen.dart';
import 'package:rounds/features/inbox/inbox_skeleton.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'inbox_test_kit.dart';

/// Rows as long as they come: long names of people who have left, a long
/// title, a one-word title wider than a small phone's row at large text,
/// each waiting on a reply, New and Earlier.
List<InboxItem> longRows() => [
  InboxItem(
    id: 'long-new',
    kind: PushKind.eventNew,
    eventId: 'potluck',
    actorId: 'left-1',
    actorName: 'Maximiliana Wolfeschlegelstein',
    title: 'Friendsgiving potluck, games and a long walk by the lake',
    start: holidayParty,
    createdAt: fivePmInCentral.subtract(const Duration(minutes: 5)),
  ),
  // A friend's birthday (Sprint 8), about no event, with a long name.
  InboxItem(
    id: 'birthday',
    kind: PushKind.birthday,
    actorId: 'left-3',
    actorName: 'Anastasia Montgomery-Fairweather',
    title: '',
    createdAt: fivePmInCentral.subtract(const Duration(hours: 1)),
  ),
  InboxItem(
    id: 'long-word',
    kind: PushKind.rsvpNudge,
    eventId: 'word',
    actorId: 'left-2',
    actorName: 'Bartholomew Featherstonehaugh',
    title: 'Supercalifragilisticexpialidocious',
    start: holidayParty,
    createdAt: fivePmInCentral.subtract(const Duration(hours: 3)),
  ),
  inboxRow(
    id: 'moved',
    kind: PushKind.eventChanged,
    changed: {InboxChange.time, InboxChange.place},
    ago: const Duration(days: 3),
  ),
  inboxRow(
    id: 'reminder',
    kind: PushKind.reminder,
    noActor: true,
    lead: ReminderLead.week,
    title: 'Secret Santa night at Priya’s, bring a wrapped gift',
    ago: const Duration(days: 9),
  ),
];

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('the list with long names and titles: nothing is clipped '
          'and each Reply can be tapped $where', (tester) async {
        final world = InboxWorld(items: longRows());
        world.inbox
          ..seenAt = fivePmInCentral.subtract(const Duration(days: 1))
          ..waitingRsvp.addAll({'potluck', 'word'});
        await world.pump(tester, phone: phone, textScale: scale);
        await openInbox(tester);
        expect(tester.takeException(), isNull);

        await expectReachable(tester, onInbox(find.byType(TopBarBack)));
        for (final words in [
          strings.inboxTitle,
          strings.inboxSectionNew.toUpperCase(),
          strings.inboxSectionEarlier.toUpperCase(),
          '5 minutes ago',
          '3 hours ago',
          'Wednesday',
          strings.inboxLastWeek,
        ]) {
          await expectReachable(
            tester,
            onInbox(find.text(words)),
            tappable: false,
          );
        }
        for (final row in tester.widgetList<InboxRow>(
          onInbox(find.byType(InboxRow)),
        )) {
          await expectReachable(
            tester,
            onInbox(find.byWidget(row)),
            tappable: false,
          );
        }
        final replies = onInbox(
          find.widgetWithText(AppButton, strings.inboxReply),
        );
        expect(replies, findsNWidgets(2));
        for (var i = 0; i < 2; i++) {
          await expectReachable(tester, replies.at(i), whole: true);
        }
        expectNoBrokenWords(tester, within: find.byType(InboxScreen));
        expect(tester.takeException(), isNull);
      });

      testWidgets('"Nothing new" fits $where', (tester) async {
        final world = InboxWorld();
        await world.pump(tester, phone: phone, textScale: scale);
        await openInbox(tester);

        for (final words in [
          strings.inboxTitle,
          strings.inboxEmptyTitle,
          strings.inboxEmptyMessage,
        ]) {
          await expectReachable(
            tester,
            onInbox(find.text(words)),
            tappable: false,
          );
        }
        expectNoBrokenWords(tester, within: find.byType(InboxScreen));
        expect(tester.takeException(), isNull);
      });

      testWidgets('the skeleton fits $where', (tester) async {
        final world = InboxWorld(items: longRows());
        await world.pump(tester, phone: phone, textScale: scale);
        final hold = world.inbox.hold = Completer<void>();
        await openInbox(tester, settle: false);
        // Past the quiet start, once the skeleton has faded in.
        await tester.pump(LoadingTiming.quietFor);
        await tester.pump(AppDurations.durationSlow);
        expect(onInbox(find.byType(InboxSkeleton)), findsOneWidget);
        expect(tester.takeException(), isNull);
        hold.complete();
        world.inbox.hold = null;
        await tester.pumpAndSettle();
      });

      testWidgets('the error state fits $where', (tester) async {
        final world = InboxWorld();
        world.inbox.failure = const InboxFailure(InboxProblem.unreachable);
        await world.pump(tester, phone: phone, textScale: scale);
        await openInbox(tester);

        for (final words in [
          strings.inboxLoadFailedTitle,
          strings.inboxLoadFailedMessage,
        ]) {
          await expectReachable(
            tester,
            onInbox(find.text(words)),
            tappable: false,
          );
        }
        await expectReachable(
          tester,
          onInbox(find.text(strings.errorStateTryAgain)),
        );
        expectNoBrokenWords(tester, within: find.byType(InboxScreen));
        expect(tester.takeException(), isNull);
      });

      testWidgets('Home\'s top bar with the bell and its dot fits $where', (
        tester,
      ) async {
        final world = InboxWorld(items: longRows());
        await world.pump(tester, phone: phone, textScale: scale);

        await expectReachable(tester, bell, whole: true);
        expect(bellButton(tester).showDot, isTrue);
        expectNoBrokenWords(tester, within: find.byType(AppTopBar));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
