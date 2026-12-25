import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_card_words.dart';
import '../chat/chat_message.dart';
import '../chat/chat_words.dart';
import '../event/event_when_words.dart';

/// The crew chat card's last line (V2CrewChatCard: "Jordan: Saturday works
/// for me."): who sent it, which shows in `text`, and its words, which show
/// in `text-muted`. [sender] is null for a line with no one in it.
typedef CrewChatCardLine = ({String? sender, String text});

/// How the Crew tab's crew chat card words its last message and its time,
/// from the strings file in the phone's region (Chat piece 2).
extension CrewChatCardWords on AppLocalizations {
  /// The line for the crew chat's [last] message: its sender's first name,
  /// "You" for [viewerId]'s own, and its text on one line; "Say hi to The
  /// Usuals" with none (V2CrewChatCard); a grey line's own words, and
  /// "Update Rounds to see this" for a kind this build can't show, and a
  /// card's own words ("Priya asked who's free"), as the
  /// event page's Chat card words them (`chatCardLine`). Null for a grey
  /// line this build can't read, which leaves the heading alone.
  ///
  /// [nameOf] gives a member's first name, or null for someone who left,
  /// who reads as someone who left.
  CrewChatCardLine? crewChatCardLine(
    ChatMessage? last, {
    required String groupName,
    required String? viewerId,
    required String? Function(String personId) nameOf,
    required PhoneTimeZone zone,
    required bool twentyFourHour,
  }) {
    if (last == null) return (sender: null, text: crewChatSayHi(groupName));
    if (last.isSystem || last.isUnknown || last.card != null) {
      final line = chatCardLine(
        last,
        viewerId: viewerId,
        nameOf: nameOf,
        zone: zone,
        twentyFourHour: twentyFourHour,
      );
      return line == null ? null : (sender: null, text: line);
    }
    final author = last.authorId;
    final name = author != null && author == viewerId
        ? chatYou
        : (author == null ? null : nameOf(author)) ?? santaSomeoneWhoLeft;
    return (
      sender: crewChatCardSender(name),
      text: last.body.trim().replaceAll(RegExp(r'\s+'), ' '),
    );
  }

  /// When [sentAt] came, as the card says it: the time today ("12:41 PM"),
  /// then as the thread's day separators say a day ("Yesterday",
  /// "Tuesday", "Nov 3").
  String crewChatCardWhen(
    DateTime sentAt, {
    required DateTime now,
    required PhoneTimeZone zone,
    required bool twentyFourHour,
  }) {
    final day = zone.dayOf(sentAt);
    final today = zone.dayOf(now);
    if (day.daysUntil(today) <= 0) {
      return eventClockTime(
        zone.wallClock(sentAt),
        twentyFourHour: twentyFourHour,
      );
    }
    return chatDay(day, today: today);
  }
}
