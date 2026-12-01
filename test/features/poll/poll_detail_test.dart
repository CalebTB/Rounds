// A date poll's counts (Sprint 7): who answered, how many can, the host's
// ranking and the tinted best day, over the active members only.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/poll/poll_detail.dart';
import 'package:rounds/features/poll/poll_draft.dart';
import 'package:rounds/features/poll/poll_option.dart';

void main() {
  const fri = PollOption(id: 'fri', start: StartsOn(CalendarDay(2026, 12, 4)));
  const sat = PollOption(id: 'sat', start: StartsOn(CalendarDay(2026, 12, 5)));
  const nextFri = PollOption(
    id: 'next-fri',
    start: StartsOn(CalendarDay(2026, 12, 11)),
  );
  final at = DateTime.utc(2026, 11, 28);
  final poll = PollDetail(
    options: const [fri, sat, nextFri],
    votes: const {
      'fri': {'sam': true, 'jordan': false, 'left': true},
      'sat': {'sam': true, 'jordan': true, 'left': true},
      'next-fri': {'sam': true, 'jordan': true, 'left': true},
    },
    votedAt: {'sam': at, 'jordan': at, 'left': at},
  );
  const members = ['sam', 'jordan', 'alex'];

  test('a vote is Can, Can\'t, or none for a day not answered', () {
    expect(poll.voteOf('fri', 'sam'), isTrue);
    expect(poll.voteOf('fri', 'jordan'), isFalse);
    expect(poll.voteOf('fri', 'alex'), isNull);
    expect(poll.voteOf('fri', null), isNull);
  });

  test('answered means voted on any day', () {
    expect(poll.hasAnswered('jordan'), isTrue);
    expect(poll.hasAnswered('alex'), isFalse);
    expect(poll.answeredCount(members), 2);
  });

  test('counts leave out anyone who has left', () {
    expect(poll.canCount('fri', members), 1);
    expect(poll.canCount('sat', members), 2);
    expect(poll.canCount('nowhere', members), 0);
  });

  test('ranked puts the most Can first, a tie keeping the earlier day', () {
    expect(poll.ranked(members).map((o) => o.id), ['sat', 'next-fri', 'fri']);
  });

  test('the best days are every day tied for the most Can', () {
    expect(poll.bestOptionIds(members), {'sat', 'next-fri'});
    expect(PollDetail(options: const [fri]).bestOptionIds(members), isEmpty);
  });

  group('PollDraft', () {
    test('trims its texts, keeps the days in order, each once', () {
      final draft = PollDraft(
        title: ' Game night ',
        days: const [
          CalendarDay(2026, 12, 11),
          CalendarDay(2026, 12, 4),
          CalendarDay(2026, 12, 11),
        ],
        time: const ClockTime(19, 0),
        note: '  ',
      );
      expect(draft.title, 'Game night');
      expect(draft.days, const [
        CalendarDay(2026, 12, 4),
        CalendarDay(2026, 12, 11),
      ]);
      expect(draft.note, isNull);
    });

    test('can be sent with a name and between the fewest and most days', () {
      PollDraft withDays(int count, {String title = 'Game night'}) => PollDraft(
        title: title,
        days: [for (var i = 1; i <= count; i++) CalendarDay(2026, 12, i)],
      );
      bool sendable(PollDraft draft) => draft.canSend(minDays: 2, maxDays: 5);
      expect(sendable(withDays(1)), isFalse);
      expect(sendable(withDays(2)), isTrue);
      expect(sendable(withDays(5)), isTrue);
      expect(sendable(withDays(6)), isFalse);
      expect(sendable(withDays(3, title: '   ')), isFalse);
    });
  });
}
