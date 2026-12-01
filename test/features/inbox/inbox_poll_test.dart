// A date poll's rows in the bell's list (MvpInbox's Vote row; Sprint 7):
// poll_new as the board words it, poll_nudge and poll_picked, the picked
// day on this phone's clock; Vote on a poll_new or poll_nudge row while
// the poll is open and you haven't voted, coral only when it is the first
// button down the list; each opens the event page; and the kinds' names.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_row.dart';
import 'package:rounds/features/inbox/inbox_row_reader.dart';
import 'package:rounds/features/inbox/inbox_view.dart';
import 'package:rounds/features/inbox/inbox_words.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../../support/router_path.dart';
import 'inbox_test_kit.dart';

/// Sam's poll row about Game night: [kind] poll_new unless told, [ago]
/// before 5 PM, with [start] for a picked one.
InboxItem pollRow({
  PushKind kind = PushKind.pollNew,
  String id = 'poll',
  String eventId = 'game-night',
  EventStart? start,
  Duration ago = const Duration(hours: 3),
}) => InboxItem(
  id: id,
  kind: kind,
  eventId: eventId,
  actorId: sam.id,
  actorName: sam.firstName,
  title: 'Game night',
  start: start,
  timeZone: 'America/Chicago',
  createdAt: fivePmInCentral.subtract(ago),
);

/// 7 PM on Sat, Dec 5 in Central: the day picked.
final pickedSaturday = StartsAt(
  zone.momentAt(const CalendarDay(2026, 12, 5), const ClockTime(19, 0)),
);

String said(InboxItem item, {FakeTimeZone phone = zone, bool h24 = false}) =>
    strings.inboxSentenceText(item, phone, twentyFourHour: h24);

List<AppButton> buttonsDown(WidgetTester tester) => tester
    .widgetList<AppButton>(
      onInbox(
        find.descendant(
          of: find.byType(InboxRow),
          matching: find.byType(AppButton),
        ),
      ),
    )
    .toList();

InboxRow rowSaying(WidgetTester tester, String words) => tester
    .widgetList<InboxRow>(onInbox(find.byType(InboxRow)))
    .singleWhere(
      (row) =>
          '${row.sentence.before}${row.sentence.name ?? ''}${row.sentence.after}'
              .contains(words),
    );

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  group('the kinds', () {
    test('poll_new, poll_nudge and poll_picked are known by their server '
        'names, and each opens the event page', () {
      for (final (name, kind) in [
        ('poll_new', PushKind.pollNew),
        ('poll_nudge', PushKind.pollNudge),
        ('poll_picked', PushKind.pollPicked),
      ]) {
        expect(PushKind.fromServer(name), kind);
        expect(kind.serverName, name);
        expect(kind.isSanta, isFalse);
        expect(
          PushTarget(kind: kind, eventId: 'game-night').location,
          AppRoutes.eventOn(AppRoutes.home, 'game-night'),
        );
      }
    });

    test('poll_new and poll_nudge ask your vote; poll_picked only tells', () {
      expect(pollRow().asks, InboxAsk.poll);
      expect(pollRow(kind: PushKind.pollNudge).asks, InboxAsk.poll);
      expect(
        pollRow(kind: PushKind.pollPicked, start: pickedSaturday).asks,
        isNull,
      );
    });
  });

  group('sentences', () {
    test('a new poll, as MvpInbox draws it, with the name apart for bold', () {
      final words = strings.inboxSentence(
        pollRow(),
        zone,
        twentyFourHour: false,
      );
      expect(words.before, '');
      expect(words.name, 'Sam');
      expect(words.after, ' wants to find a date for Game night.');
    });

    test('a nudge to vote', () {
      expect(
        said(pollRow(kind: PushKind.pollNudge)),
        'Sam nudged you to vote on Game night.',
      );
    });

    test('the day picked, on this phone: 7 PM Central reads 8 PM in '
        'Eastern, and 24-hour time on a phone set to it', () {
      final picked = pollRow(kind: PushKind.pollPicked, start: pickedSaturday);
      expect(
        said(picked),
        'Sam set the date for Game night: Sat, Dec 5 at 7 PM.',
      );
      expect(
        said(picked, phone: FakeTimeZone.eastern),
        'Sam set the date for Game night: Sat, Dec 5 at 8 PM.',
      );
      expect(
        said(picked, h24: true),
        'Sam set the date for Game night: Sat, Dec 5 at 19:00.',
      );
    });

    test('a day picked with no time reads the same date anywhere', () {
      final picked = pollRow(
        kind: PushKind.pollPicked,
        start: const StartsOn(CalendarDay(2026, 12, 5)),
      );
      expect(
        said(picked, phone: const FakeTimeZone(Duration(hours: 9))),
        'Sam set the date for Game night: Sat, Dec 5.',
      );
    });
  });

  group('reading a row', () {
    Map<String, Object?> row(String kind, Map<String, Object?> data) => {
      'id': 'n1',
      'kind': kind,
      'event_id': 'game-night',
      'actor_id': sam.id,
      'data': data,
      'created_at': '2026-11-28T21:00:00+00:00',
    };

    test('poll_new and poll_nudge have no day, and are read without one', () {
      for (final kind in ['poll_new', 'poll_nudge']) {
        final item = InboxRowReader.read(
          row(kind, {
            'title': 'Game night',
            'time_zone': 'America/Chicago',
            'actor_name': 'Sam',
          }),
        );
        expect(item, isNotNull);
        expect(item!.start, isNull);
        expect(item.title, 'Game night');
        expect(item.actorName, 'Sam');
      }
    });

    test('poll_picked reads the day picked, and is left out without one', () {
      final item = InboxRowReader.read(
        row('poll_picked', {
          'title': 'Game night',
          'starts_at': '2026-12-06T01:00:00Z',
          'time_zone': 'America/Chicago',
          'actor_name': 'Sam',
        }),
      );
      expect(item!.start, pickedSaturday);
      expect(
        InboxRowReader.read(row('poll_picked', {'title': 'Game night'})),
        isNull,
      );
      // An event's rows still need their day.
      expect(
        InboxRowReader.read(row('event_new', {'title': 'Game night'})),
        isNull,
      );
    });
  });

  test('the view waits on a poll only while it is in the poll set', () {
    final view = InboxView(
      items: [pollRow()],
      seenBefore: null,
      waiting: (rsvp: {'game-night'}, santa: {}, poll: {}),
    );
    expect(view.waitsOnYou(pollRow()), isFalse);
    final waiting = InboxView(
      items: [pollRow()],
      seenBefore: null,
      waiting: (rsvp: {}, santa: {}, poll: {'game-night'}),
    );
    expect(waiting.waitsOnYou(pollRow()), isTrue);
  });

  testWidgets('MvpInbox: Reply on the invite, coral, then Vote on the new '
      'poll, fill; no Vote once you have voted or on the picked row', (
    tester,
  ) async {
    final invite = inboxRow(id: 'invite', ago: const Duration(hours: 2));
    final world = InboxWorld(
      items: [
        invite,
        pollRow(),
        pollRow(
          id: 'voted',
          eventId: 'trivia',
          kind: PushKind.pollNudge,
          ago: const Duration(hours: 4),
        ),
        pollRow(
          id: 'picked',
          eventId: 'brunch',
          kind: PushKind.pollPicked,
          start: pickedSaturday,
          ago: const Duration(days: 1),
        ),
      ],
    );
    world.inbox.waitingRsvp.add('holiday-party');
    world.inbox.waitingPoll.add('game-night');
    await world.pump(tester);
    await openInbox(tester);

    expect(rowSaying(tester, 'Holiday party').action, strings.inboxReply);
    expect(
      rowSaying(tester, 'wants to find a date').action,
      strings.inboxPollVote,
    );
    expect(rowSaying(tester, 'nudged you to vote').action, isNull);
    expect(rowSaying(tester, 'set the date').action, isNull);
    expect(buttonsDown(tester).map((b) => b.tone), [
      AppButtonTone.accent,
      AppButtonTone.secondary,
    ]);
  });

  testWidgets('a Vote first down the list is the coral one, and it opens '
      'the poll\'s event page inside Home', (tester) async {
    final world = InboxWorld(items: [pollRow(kind: PushKind.pollNudge)]);
    world.inbox.waitingPoll.add('game-night');
    await world.pump(tester);
    await openInbox(tester);

    expect(buttonsDown(tester).single.tone, AppButtonTone.accent);
    await tester.tap(onInbox(find.text(strings.inboxPollVote)));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.eventOn(AppRoutes.home, 'game-night'));
  });
}
