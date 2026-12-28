// What `group_limits` answers, read on the phone (limits-1, Part G): a
// free group, a group with Rounds+, and a group whose Rounds+ ended.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/group_limits.dart';

Map<String, dynamic> answer({
  bool hasPlus = false,
  Map<String, dynamic>? crewChat,
  Map<String, dynamic>? month,
}) => {
  'has_plus': hasPlus,
  'any_emoji': hasPlus,
  'wish_links_max_count': hasPlus ? 30 : 10,
  'poll_choices_max_count': hasPlus ? 12 : 6,
  'poll_max_days': hasPlus ? 10 : 5,
  'with_plus': {
    'wish_links_max_count': 30,
    'poll_choices_max_count': 12,
    'poll_max_days': 10,
  },
  'crew_chat':
      crewChat ??
      {
        'keep_days': hasPlus ? null : 365,
        'locked_before': null,
        'clears_at': null,
      },
  'event_chat': {'keep_days': 7, 'month': month},
};

void main() {
  test('a free group reads as the free numbers, and a crew chat kept a '
      'year', () {
    final limits = GroupLimits.fromJson(answer());

    expect(
      limits,
      const GroupLimits(
        hasPlus: false,
        anyEmoji: false,
        wishLinksMaxCount: 10,
        pollChoicesMaxCount: 6,
        pollMaxDays: 5,
        crewChat: CrewChatKeep(keepDays: 365),
        eventChat: EventChatKeep(keepDays: 7),
      ),
    );
    expect(limits.crewChat.isKept, isFalse);
  });

  test('a group with Rounds+ reads as its raised numbers, and a crew chat '
      'that is kept', () {
    final limits = GroupLimits.fromJson(answer(hasPlus: true));

    expect(limits.hasPlus, isTrue);
    expect(limits.anyEmoji, isTrue);
    expect(limits.wishLinksMaxCount, 30);
    expect(limits.pollChoicesMaxCount, 12);
    expect(limits.pollMaxDays, 10);
    expect(limits.crewChat, const CrewChatKeep());
    expect(limits.crewChat.isKept, isTrue);
    expect(limits.crewChat.keepDays, isNull);
  });

  test('what Rounds+ would give is never read: the answer is the same '
      'with or without it', () {
    final without = answer()..remove('with_plus');
    expect(GroupLimits.fromJson(without), GroupLimits.fromJson(answer()));
  });

  test('a group whose Rounds+ ended says what is locked and when it '
      'clears, in UTC', () {
    final keep = GroupLimits.fromJson(
      answer(
        crewChat: {
          'keep_days': 365,
          'locked_before': '2026-12-01T12:00:00-06:00',
          'clears_at': '2027-01-30T18:00:00+00:00',
        },
      ),
    ).crewChat;

    expect(keep.lockedBefore, DateTime.utc(2026, 12, 1, 18));
    expect(keep.lockedBefore!.isUtc, isTrue);
    expect(keep.clearsAt, DateTime.utc(2027, 1, 30, 18));
    expect(keep.isKept, isFalse);
  });

  test('a message is locked when it was sent at or before the lock, and '
      'never when nothing is locked', () {
    final lock = DateTime.utc(2026, 12, 1, 18);
    final keep = CrewChatKeep(keepDays: 365, lockedBefore: lock);

    expect(keep.locks(lock.subtract(const Duration(seconds: 1))), isTrue);
    expect(keep.locks(lock), isTrue);
    expect(keep.locks(lock.toLocal()), isTrue);
    expect(keep.locks(lock.add(const Duration(seconds: 1))), isFalse);
    expect(const CrewChatKeep(keepDays: 365).locks(lock), isFalse);
    expect(const CrewChatKeep().locks(lock), isFalse);
  });

  test('an event\'s chat is kept a week in a free group, and a month with '
      'Rounds+, saying when it starts to say so', () {
    expect(
      GroupLimits.fromJson(answer()).eventChat,
      const EventChatKeep(keepDays: 7),
    );
    final keep = GroupLimits.fromJson(
      answer(
        hasPlus: true,
        month: {'keep_days': 30, 'warn_days': 3, 'ended_by': null},
      ),
    ).eventChat;
    const month = EventChatMonth(keepDays: 30, warnDays: 3);
    expect(keep, const EventChatKeep(keepDays: 7, month: month));
    expect(keep.monthFor(DateTime.utc(2026, 11, 28)), month);
    // A date poll with no day yet will have it too.
    expect(keep.monthFor(null), month);
  });

  test('once Rounds+ has ended, only events over by then keep the month', () {
    final keep = GroupLimits.fromJson(
      answer(
        month: {
          'keep_days': 30,
          'warn_days': 3,
          'ended_by': '2026-12-01T12:00:00-06:00',
        },
      ),
    ).eventChat;
    final ended = DateTime.utc(2026, 12, 1, 18);
    expect(keep.month!.endedBy, ended);
    expect(keep.monthFor(ended), isNotNull);
    expect(keep.monthFor(ended.toLocal()), isNotNull);
    expect(keep.monthFor(ended.add(const Duration(seconds: 1))), isNull);
    expect(keep.monthFor(null), isNull);
  });

  test('an answer missing a limit is an error, never a number made up '
      'here', () {
    expect(
      () => GroupLimits.fromJson(answer()..remove('poll_max_days')),
      throwsA(isA<TypeError>()),
    );
    expect(
      () => GroupLimits.fromJson(answer()..remove('crew_chat')),
      throwsA(isA<TypeError>()),
    );
    expect(
      () => GroupLimits.fromJson(answer()..remove('event_chat')),
      throwsA(isA<TypeError>()),
    );
  });
}
