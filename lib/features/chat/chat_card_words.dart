import '../../core/clock/phone_time_zone.dart';
import '../../core/config/app_config.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_line_words.dart';
import 'chat_message.dart';

/// How the event page's Chat card words its line (MvpEvent: "Priya:
/// anyone doing green beans?"), from the strings file.
extension ChatCardWords on AppLocalizations {
  /// The line for the chat's [last] message: its sender's first name and
  /// its text on one line, "You" for [viewerId]'s own; a grey line's own
  /// words (`chatLineText`); "No messages yet" with none; "Update Rounds
  /// to see this" for a message of a kind this build can't show; for a
  /// crew chat's card, "Priya asked who's free" or "Priya made an event",
  /// and for a poll in either chat "Priya started a poll" (Chat piece 2);
  /// for the cards Rounds posts about the event's photos, "Rounds asked
  /// for photos" and "This chat clears soon" (photos-2). Null for
  /// a grey line this build can't read, which leaves the heading alone.
  ///
  /// [nameOf] gives a member's first name, or null for someone who left,
  /// who reads as someone who left.
  String? chatCardLine(
    ChatMessage? last, {
    required String? viewerId,
    required String? Function(String personId) nameOf,
    required PhoneTimeZone zone,
    required bool twentyFourHour,
  }) {
    if (last == null) return chatCardEmpty;
    if (last.isSystem) {
      final line = last.line;
      if (line == null) return null;
      return chatLineText(
        line,
        zone,
        viewerId: viewerId,
        twentyFourHour: twentyFourHour,
      );
    }
    if (last.isUnknown) return chatUnknownKind(AppConfig.appName);
    final author = last.authorId;
    final name = author != null && author == viewerId
        ? chatYou
        : (author == null ? null : nameOf(author)) ?? santaSomeoneWhoLeft;
    return switch (last.card) {
      ChatHeadcountCard() => chatCardAsked(name),
      ChatEventCard() => chatCardMadeEvent(name),
      ChatPollCard() => chatCardStartedPoll(name),
      ChatPhotoAskCard() => photosAskCardLine(AppConfig.appName),
      ChatPhotoLastCallCard() => photosAskCardLineClears,
      null => chatCardLast(name, _oneLine(last.body)),
    };
  }

  /// A message of several lines as one, its line breaks and runs of
  /// spaces made single spaces.
  static String _oneLine(String body) =>
      body.trim().replaceAll(RegExp(r'\s+'), ' ');
}
