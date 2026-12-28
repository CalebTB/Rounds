// How chat words its days and its notice, and how its rows are laid out,
// on a phone in Central: the day separators (Today, Yesterday, a weekday,
// a date), "Chat clears 7 days after the event" until it is over and for a
// poll, then the countdown to the last day it can be read; the New line,
// runs, and a waiting message the server already has.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/chat/chat_clearing.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_outbox.dart';
import 'package:rounds/features/chat/chat_rows.dart';
import 'package:rounds/features/chat/chat_thread.dart';
import 'package:rounds/features/chat/chat_words.dart';

import '../../support/app_harness.dart';
import 'chat_test_kit.dart';

ChatMessage text(String id, String authorId, DateTime at, {String? client}) =>
    ChatMessage(
      id: id,
      room: ChatRoom.event('e1'),
      authorId: authorId,
      kind: ChatMessageKind.text,
      body: id,
      sentAt: at,
      clientId: client ?? 'client-$id',
    );

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  test('day separators: Today, Yesterday, the weekday, then the date', () {
    const today = CalendarDay(2026, 11, 28);
    expect(strings.chatDay(today, today: today), 'Today');
    expect(
      strings.chatDay(const CalendarDay(2026, 11, 27), today: today),
      'Yesterday',
    );
    expect(
      strings.chatDay(const CalendarDay(2026, 11, 22), today: today),
      'Sunday',
    );
    expect(
      strings.chatDay(const CalendarDay(2026, 11, 21), today: today),
      'Nov 21',
    );
    expect(
      strings.chatDay(const CalendarDay(2025, 12, 30), today: today),
      'Dec 30, 2025',
    );
  });

  group('the notice', () {
    final ends = central(11, 29, 0);
    String say(DateTime now, {DateTime? endsAt}) => strings
        .chatNotice(endsAt: endsAt, now: now, keepDays: 7, zone: zone)
        .words;

    test('before and during the event, and for a poll with no end', () {
      expect(
        say(central(11, 28, 23, 59), endsAt: ends),
        strings.chatClearsAfter(7),
      );
      expect(say(central(12, 20, 12)), strings.chatClearsAfter(7));
      expect(
        strings
            .chatNotice(endsAt: null, now: ends, keepDays: 7, zone: zone)
            .countingDown,
        isFalse,
      );
    });

    test('after it, the whole days to the last day it can be read', () {
      expect(say(ends, endsAt: ends), 'Chat clears in 6 days');
      expect(say(central(11, 30, 12), endsAt: ends), 'Chat clears in 5 days');
      expect(say(central(12, 4, 23), endsAt: ends), 'Chat clears in 1 day');
      expect(say(central(12, 5, 9), endsAt: ends), 'Chat clears today');
      // Not cleared yet, a little late: still today, never less.
      expect(say(central(12, 6, 0, 5), endsAt: ends), 'Chat clears today');
      expect(
        strings
            .chatNotice(endsAt: ends, now: ends, keepDays: 7, zone: zone)
            .countingDown,
        isTrue,
      );
    });

    test('the last day it can be read is the day before a clear at the '
        'start of a day, and the same day as any other', () {
      CalendarDay last(DateTime clears) =>
          ChatClearing.lastDayOf(clears.toUtc(), zone: zone);
      expect(last(central(12, 6, 0)), const CalendarDay(2026, 12, 5));
      expect(last(central(12, 1, 0)), const CalendarDay(2026, 11, 30));
      expect(last(central(12, 6, 0, 1)), const CalendarDay(2026, 12, 6));
      expect(last(central(12, 6, 18)), const CalendarDay(2026, 12, 6));
    });

    test('kept a month, it counts the same days but turns to the '
        'countdown\'s color only for the last three (photos-2)', () {
      ChatNotice month(DateTime now) => strings.chatNotice(
        endsAt: ends,
        now: now,
        keepDays: 30,
        warnDays: 3,
        zone: zone,
      );
      expect(month(central(11, 28, 12)), (
        words: 'Chat clears 30 days after the event',
        countingDown: false,
      ));
      expect(month(central(11, 29, 10)), (
        words: 'Chat clears in 29 days',
        countingDown: false,
      ));
      expect(month(central(12, 24, 23)), (
        words: 'Chat clears in 4 days',
        countingDown: false,
      ));
      expect(month(central(12, 25, 10)), (
        words: 'Chat clears in 3 days',
        countingDown: true,
      ));
      expect(month(central(12, 28, 10)), (
        words: 'Chat clears today',
        countingDown: true,
      ));
    });

    test('a clear at a time other than midnight counts that day', () {
      // An end at 6 PM Central clears at 6 PM a week on.
      final evening = central(11, 28, 18);
      expect(say(central(12, 5, 9), endsAt: evening), 'Chat clears today');
      expect(say(central(12, 4, 9), endsAt: evening), 'Chat clears in 1 day');
    });
  });

  group('rows', () {
    List<ChatRow> rows(
      List<ChatMessage> messages, {
      String? firstUnreadId,
      List<ChatOutboxEntry> waiting = const [],
      Set<String> sending = const {},
    }) => chatRows(
      messages: messages,
      reported: const {},
      firstUnreadId: firstUnreadId,
      waiting: waiting,
      sending: sending,
      viewerId: sam.id,
      zone: zone,
    );

    test('days, the New line, and runs that break after five minutes', () {
      final laid = rows([
        text('a', jordan.id, central(11, 27, 9)),
        text('b', jordan.id, central(11, 28, 9)),
        text('c', jordan.id, central(11, 28, 9, 5)),
        text('d', jordan.id, central(11, 28, 9, 11)),
        text('e', sam.id, central(11, 28, 9, 12)),
      ], firstUnreadId: 'c');
      expect(laid.map((row) => row.key), [
        'day 2026-11-27',
        'text a',
        'day 2026-11-28',
        'text b',
        'new',
        'text c',
        'text d',
        'own client-e',
      ]);
      final texts = laid.whereType<ChatTextRow>().toList();
      expect(
        [for (final row in texts) (row.startsRun, row.endsRun)],
        [
          (true, true),
          (true, true),
          // The New line splits b from c; d came six minutes after c.
          (true, true),
          (true, true),
          (true, true),
        ],
      );
    });

    test('a run joins within five minutes, with nothing between', () {
      final laid = rows([
        text('a', jordan.id, central(11, 28, 9)),
        text('b', jordan.id, central(11, 28, 9, 5)),
        text('c', jordan.id, central(11, 28, 9, 9)),
      ]).whereType<ChatTextRow>();
      expect(
        [for (final row in laid) (row.startsRun, row.endsRun)],
        [(true, false), (false, false), (false, true)],
      );
    });

    test('waiting messages come after the sent ones, each on its own, and '
        'one the server has shows once', () {
      ChatOutboxEntry entry(String id, {bool failed = false}) =>
          ChatOutboxEntry(
            clientId: id,
            room: ChatRoom.event('e1'),
            authorId: sam.id,
            body: id,
            createdAt: central(11, 28, 8),
            failed: failed,
          );
      final laid = rows(
        [text('sent', sam.id, central(11, 28, 9), client: 'landed')],
        waiting: [
          entry('landed'),
          entry('waits'),
          entry('fails', failed: true),
          entry('going'),
        ],
        sending: {'going'},
      ).whereType<ChatTextRow>().toList();
      expect(
        [for (final row in laid) row.key],
        ['own landed', 'own waits', 'own fails', 'own going'],
      );
      expect(
        [for (final row in laid) row.status],
        [
          ChatOwnStatus.time,
          ChatOwnStatus.waiting,
          ChatOwnStatus.failed,
          ChatOwnStatus.time,
        ],
      );
      expect(laid.skip(1).every((row) => row.startsRun && row.endsRun), isTrue);
    });
  });

  test('the New line goes above the first message after the last read, '
      'not your own, nor a line for your own change', () {
    final messages = [
      text('old', jordan.id, central(11, 28, 9)),
      text('mine', sam.id, central(11, 28, 10)),
      text('theirs', jordan.id, central(11, 28, 11)),
    ];
    expect(
      ChatThread.firstUnread(
        messages,
        readBefore: central(11, 28, 9, 30),
        viewerId: sam.id,
      ),
      'theirs',
    );
    expect(
      ChatThread.firstUnread(messages, readBefore: null, viewerId: sam.id),
      'old',
    );
    expect(
      ChatThread.firstUnread(
        messages,
        readBefore: central(11, 28, 12),
        viewerId: sam.id,
      ),
      isNull,
    );
  });
}
