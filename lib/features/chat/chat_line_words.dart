import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import '../event/event_when_words.dart';
import '../events/event_start.dart';
import 'chat_line.dart';

/// How a grey system line in chat reads (MvpChat: "Jordan moved the time
/// to 5 PM"), from the strings file in the phone's region (Sprint 1,
/// decision 22). The thread and the event page's Chat card both say it.
///
/// A start reads as the bell's list writes a moved event: the day and the
/// time on this phone ("Sat, Nov 21 at 5 PM"), or the day alone for a day
/// with no time. The line keeps only the new start, so it can't tell
/// whether the day changed, and says both.
extension ChatLineWords on AppLocalizations {
  /// The line's words. [viewerId] is the signed-in person: their own
  /// change reads "You …". An actor whose name wasn't kept reads as
  /// someone who left.
  String chatLineText(
    ChatLine line,
    PhoneTimeZone zone, {
    required String? viewerId,
    required bool twentyFourHour,
  }) {
    final name = line.actorId != null && line.actorId == viewerId
        ? chatYou
        : line.actorName ?? santaSomeoneWhoLeft;
    String when(EventStart start) => _when(start, zone, twentyFourHour);
    // The place after an edit: its name, or its address when it has none.
    final place = switch (line) {
      ChatLineEdited(:final placeName, :final address) => placeName ?? address,
      _ => null,
    };
    return switch (line) {
      ChatLineEdited(time: true, place: true, :final start) =>
        place == null
            ? chatLineMovedTimeChangedPlace(name, when(start))
            : chatLineMovedTimeAndPlace(name, when(start), place),
      ChatLineEdited(place: true) =>
        place == null
            ? chatLineChangedPlace(name)
            : chatLineMovedPlace(name, place),
      ChatLineEdited(:final start) => chatLineMovedTime(name, when(start)),
      ChatLinePicked(:final start) => chatLinePicked(name, when(start)),
      ChatLineCancelled() => chatLineCancelled(name),
      ChatLineMadeEvent(:final title) => chatLineMadeEvent(name, title),
      // Chat piece 4's line carries only ids, so here, as on the event
      // page's Chat card, it says what kind of thing was made. The thread
      // names it, read from the thing itself (`MadeLineText`).
      ChatLineMade(:final made) => switch (made) {
        ChatMade.bring => chatMadeBringNone(name),
        ChatMade.cost => chatMadeCostNone(name),
        ChatMade.event => chatMadeEventNone(name),
        ChatMade.poll => chatMadePollNone(name),
      },
      ChatLineBirthdayToday(:final personName) => chatLineBirthdayToday(
        personName,
      ),
      // The day they go, on this phone's calendar.
      ChatLineClearing(:final clearsAt) => limitsChatClearing(
        zone.wallClock(clearsAt),
      ),
    };
  }

  /// The day and time on this phone, or the day alone with no time.
  String _when(EventStart start, PhoneTimeZone zone, bool twentyFourHour) =>
      switch (start) {
        StartsAt(:final moment) => inboxDayAt(
          zone.wallClock(moment),
          eventClockTime(
            zone.wallClock(moment),
            twentyFourHour: twentyFourHour,
          ),
        ),
        StartsOn(:final day) => eventDay(day.toDateTime()),
      };
}
