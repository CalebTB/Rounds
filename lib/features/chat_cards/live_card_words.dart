import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import '../event/event_when_words.dart';
import '../events/event_start.dart';
import '../events/rsvp_response.dart';
import 'chat_card_event.dart';

/// How the chat's live cards word their parts (Chat piece 5), from the
/// strings file.
extension LiveCardWords on AppLocalizations {
  /// The event card's line under its name (V2ChatCardRsvp): "Sun, Nov 29
  /// · 1 PM · Sam's place", the day and time on this phone, then the
  /// place's name or its address when it has one.
  String liveCardWhere(
    ChatCardEvent card,
    PhoneTimeZone zone, {
    required bool twentyFourHour,
  }) {
    final start = card.start;
    final when = start == null
        ? null
        : eventWhen(start, zone, twentyFourHour: twentyFourHour);
    final place = card.placeName ?? card.address;
    if (when == null) return place ?? '';
    return place == null ? when : eventDetailsTwo(when, place);
  }

  /// Beside the faces of those going (V2ChatCardRsvp): "4 going · 1
  /// maybe", "4 going" with nobody maybe, or "No answers yet".
  String liveCardCounts(ChatCardEvent card) {
    final going = card.counts[RsvpResponse.going] ?? 0;
    final maybe = card.counts[RsvpResponse.maybe] ?? 0;
    if (maybe > 0) return chatCardGoingMaybe(going, maybe);
    if (going > 0) return eventGoingCount(going);
    return chatCardNoAnswers;
  }

  /// The date poll card's line under its name (V2ChatCardPoll): "Which
  /// days work for you? · 7 PM", the time read on this phone from its
  /// first day, or the question alone when its days have no time.
  String liveCardAsk(
    ChatCardEvent card,
    PhoneTimeZone zone, {
    required bool twentyFourHour,
  }) {
    final first = card.days?.firstOrNull?.start;
    return switch (first) {
      StartsAt(:final moment) => chatCardPollAskAt(
        eventClockTime(zone.wallClock(moment), twentyFourHour: twentyFourHour),
      ),
      StartsOn() || null => pollVoteHeading,
    };
  }

  /// Beside Open on the date poll card: "6 of 9 answered", and once you
  /// have voted on every day, "7 of 9 answered · Dana picks the day" for
  /// anyone but the host ([hostName] null leaves it out).
  String liveCardAnswered(ChatCardEvent card, {required String? hostName}) {
    final days = card.days ?? const [];
    final allVoted = days.isNotEmpty && days.every((day) => day.mine != null);
    if (allVoted && hostName != null) {
      return chatCardAnsweredHostPicks(card.answered, card.asked, hostName);
    }
    return headcountAnswered(card.answered, card.asked);
  }
}
