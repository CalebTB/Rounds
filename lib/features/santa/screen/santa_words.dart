import '../../../core/clock/phone_time_zone.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../events/event_start.dart';
import '../models/santa_detail.dart';

/// How a Secret Santa reads, on its screen and on the event page's card,
/// from the strings file. The gift limit is whole US dollars.
extension SantaWords on AppLocalizations {
  /// The event page card's line: "$30 limit · 6 in · names not drawn yet"
  /// (MvpSantaEvent), or "… · names are drawn" after the draw.
  String eventSantaSummary(SantaDetail detail) {
    final count = detail.joinedIds.length;
    final limit = detail.budgetDollars;
    if (detail.isDrawn) {
      return limit == null
          ? eventSantaSummaryDrawn(count)
          : eventSantaSummaryDrawnWithLimit(limit, count);
    }
    return limit == null
        ? eventSantaSummaryOpen(count)
        : eventSantaSummaryOpenWithLimit(limit, count);
  }

  /// The line under the event page's "Join Secret Santa too?": "Going
  /// doesn't add you. $30 limit · 6 in" (MvpSantaEventAsk).
  String eventSantaQuestionWords(SantaDetail detail) {
    final count = detail.joinedIds.length;
    final limit = detail.budgetDollars;
    return limit == null
        ? eventSantaQuestionLineNoLimit(count)
        : eventSantaQuestionLine(limit, count);
  }

  /// The line under the screen's title: "$30 limit · swap on Sat, Dec 19"
  /// before the draw (MvpSanta), "You're running this one · swap on …" on
  /// the host's phone (MvpSantaHost), and "$30 limit · names are drawn ·
  /// 7 are in" after it (MvpSantaMatch). The day is the event's, on this
  /// phone's calendar.
  String santaLine(SantaDetail detail, EventStart start, PhoneTimeZone zone) {
    final limit = detail.budgetDollars;
    if (detail.isDrawn) {
      final count = detail.joinedIds.length;
      return limit == null
          ? santaLineDrawn(count)
          : santaLineDrawnWithLimit(count, limit);
    }
    final day = switch (start) {
      StartsAt(:final moment) => zone.wallClock(moment),
      StartsOn(:final day) => day.toDateTime(),
    };
    if (detail.isHost) return santaLineHost(day);
    return limit == null
        ? santaLineOpen(day)
        : santaLineOpenWithLimit(limit, day);
  }

  /// Who hasn't answered yet, under who's in so far: "You and Alex haven't
  /// answered." (MvpSanta). [youHaveNot] says whether the signed-in person
  /// is one of them; [others] are the friends' first names, in the order
  /// they joined. Two are named; past that, the first and how many more.
  String santaWaiting({
    required bool youHaveNot,
    required List<String> others,
  }) {
    if (youHaveNot) {
      return switch (others) {
        [] => santaWaitingYou,
        [final one] => santaWaitingYouAndOne(one),
        _ => santaWaitingYouAndMore(others.length),
      };
    }
    return switch (others) {
      [] => santaWaitingNobody,
      [final one] => santaWaitingOne(one),
      [final first, final second] => santaWaitingTwo(first, second),
      [final first, ...final rest] => santaWaitingMore(first, rest.length),
    };
  }
}
