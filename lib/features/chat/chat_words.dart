import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_clearing.dart';

/// Chat's notice under the top bar: its words, and whether it is counting
/// down to the clear, which MvpChatAfter draws in `sunny`.
typedef ChatNotice = ({String words, bool countingDown});

/// How the chat screen words its days and its notice, from the strings
/// file in the phone's region, on this phone's calendar.
extension ChatWords on AppLocalizations {
  /// A day separator in the thread: "Today", "Yesterday", the weekday
  /// within the week ("Saturday", MvpChatAfter), then the date ("Nov 3",
  /// with its year from an earlier year).
  String chatDay(CalendarDay day, {required CalendarDay today}) {
    final days = day.daysUntil(today);
    if (days <= 0) return chatToday;
    if (days == 1) return inboxYesterday;
    if (days < DateTime.daysPerWeek) return inboxWeekday(day.toDateTime());
    return day.year == today.year
        ? inboxDate(day.toDateTime())
        : inboxDateWithYear(day.toDateTime());
  }

  /// "Chat clears 7 days after the event" until the event is over, and for
  /// a poll, which has no end yet (Caleb, Dec 2). Once [endsAt] has passed
  /// it counts the days left on this phone's calendar: the server clears
  /// the chat [keepDays] days of 24 hours after [endsAt], and the count is
  /// the whole days until the last day it can still be read, so on that
  /// day it reads "Chat clears today" (MvpChatAfter: "Chat clears in 5
  /// days").
  ///
  /// It counts down in `sunny` from the first day, or in a chat a group's
  /// Rounds+ keeps a month, once [warnDays] days are left (V2ChatPhotoAsk,
  /// V2ChatClearsSoon).
  ChatNotice chatNotice({
    required DateTime? endsAt,
    required DateTime now,
    required int keepDays,
    int? warnDays,
    required PhoneTimeZone zone,
  }) {
    final ends = endsAt;
    if (ends == null || now.isBefore(ends)) {
      return (words: chatClearsAfter(keepDays), countingDown: false);
    }
    final left = ChatClearing.daysLeftOf(
      endsAt: ends,
      keepDays: keepDays,
      now: now,
      zone: zone,
    );
    return (
      words: chatClearsIn(left),
      countingDown: warnDays == null || left <= warnDays,
    );
  }
}
