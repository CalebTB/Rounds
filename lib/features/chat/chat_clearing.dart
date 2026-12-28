import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/clock/phone_today.dart';
import '../events/event.dart';

/// Where an event's chat stands against its clear, on this phone (Sprint
/// 9): the server deletes every message 7 days after the event's day is
/// over, or 30 in a group with Rounds+ (photos-2; `eventChatDaysProvider`
/// says which; `clear_old_chats`, from `ends_at`), and the past
/// event's page says it is coming, then that it happened (MvpEventPast:
/// "The chat was cleared on Oct 24, 7 days after the event.").
///
/// The day it clears is counted as the board counts it, the event's own
/// day on this phone's calendar plus [keepDays]: Oct 17 and 7 days is Oct
/// 24. Whether it [cleared] is the server's moment, `ends_at` plus
/// [keepDays] whole days, so the page never says it is gone while it is
/// still there.
@immutable
class ChatClearing {
  const ChatClearing({
    required this.day,
    required this.keepDays,
    required this.daysLeft,
    required this.cleared,
  });

  /// [event]'s clear as of [today], with the [keepDays] its chat has.
  /// Only for an event with a day.
  factory ChatClearing.of(
    Event event, {
    required int keepDays,
    required PhoneToday today,
    required DateTime now,
    required PhoneTimeZone zone,
  }) {
    final eventDay = event.datedStart.dayIn(zone);
    final day = CalendarDay.of(
      eventDay.toDateTime().add(Duration(days: keepDays)),
    );
    final ends = event.endsAt;
    final cleared =
        ends != null &&
        !now.isBefore(momentOf(endsAt: ends, keepDays: keepDays));
    final left = ends == null
        ? today.day.daysUntil(day)
        : daysLeftOf(endsAt: ends, keepDays: keepDays, now: now, zone: zone);
    return ChatClearing(
      day: day,
      keepDays: keepDays,
      daysLeft: left < 0 ? 0 : left,
      cleared: cleared,
    );
  }

  /// The moment the server clears the chat of an event that ends at
  /// [endsAt]: [keepDays] days of 24 hours later (`clear_old_chats`), in
  /// UTC.
  static DateTime momentOf({required DateTime endsAt, required int keepDays}) =>
      endsAt.toUtc().add(Duration(days: keepDays));

  /// Whole days on this phone's calendar from [now] to the last day the
  /// chat can still be read: the server clears it [keepDays] days of 24
  /// hours after [endsAt], so when that lands at the very start of a day
  /// here, the day before is the last. 0 on that day ("Chat clears
  /// today"); never below 0. The chat screen's notice and the past event's
  /// page both count with this, so they never disagree.
  static int daysLeftOf({
    required DateTime endsAt,
    required int keepDays,
    required DateTime now,
    required PhoneTimeZone zone,
  }) {
    final clears = momentOf(endsAt: endsAt, keepDays: keepDays);
    final left = zone.dayOf(now).daysUntil(lastDayOf(clears, zone: zone));
    return left < 0 ? 0 : left;
  }

  /// The last day on this phone's calendar a chat can be read that the
  /// server clears at [clearsAt]: the day before, when that is the very
  /// start of a day here. The chat's "This chat clears on Nov 16" names it
  /// (photos-2), so it agrees with [daysLeftOf]'s count beside it.
  static CalendarDay lastDayOf(
    DateTime clearsAt, {
    required PhoneTimeZone zone,
  }) {
    final day = zone.dayOf(clearsAt);
    final atItsStart = zone.momentAt(day).isAtSameMomentAs(clearsAt);
    return atItsStart
        ? CalendarDay.of(day.toDateTime().subtract(const Duration(days: 1)))
        : day;
  }

  /// The day it clears, as the board counts it.
  final CalendarDay day;

  /// How many days after the event it clears.
  final int keepDays;

  /// Whole days on this phone's calendar until [day]: 0 on the day itself
  /// ("Chat clears today"), and after it while the server hasn't cleared
  /// it yet.
  final int daysLeft;

  /// Whether the server has cleared it by now.
  final bool cleared;

  @override
  bool operator ==(Object other) =>
      other is ChatClearing &&
      other.day == day &&
      other.keepDays == keepDays &&
      other.daysLeft == daysLeft &&
      other.cleared == cleared;

  @override
  int get hashCode => Object.hash(day, keepDays, daysLeft, cleared);

  @override
  String toString() =>
      'ChatClearing($day, $daysLeft days left, cleared: $cleared)';
}
