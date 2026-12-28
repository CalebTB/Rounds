import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/money_words.dart';
import 'pass_cost.dart';
import 'pass_split_ask.dart';

/// How a pass's cost, its split and a renewal read.
extension PassSplitWords on AppLocalizations {
  /// Under "Split among 7" on the thank-you: "$3.57 each. It's in
  /// everyone's Money tab.", without the each when the shares differ.
  String passSplitDoneLine(PassCost cost) => switch (cost.evenEachCents) {
    final each? => passSplitDoneEach(amount(each)),
    null => passSplitDone,
  };

  /// A renewal's eyebrow on Home, by this phone's calendar: "Rounds+ ·
  /// renewed today", then yesterday, then its date.
  String passSplitRenewed(
    PassSplitAsk ask, {
    required CalendarDay today,
    required PhoneTimeZone zone,
  }) {
    final day = zone.dayOf(ask.chargedAt);
    return switch (day.daysUntil(today)) {
      <= 0 => passSplitRenewedToday,
      1 => passSplitRenewedYesterday,
      _ => passSplitRenewedOn(day.toDateTime()),
    };
  }

  /// A renewal's title: whether last time was split decides it (Decided
  /// 31).
  String passSplitAskTitle(PassSplitAsk ask) =>
      ask.lastPeopleCount > 0 ? passSplitAgainTitle : passSplitOfferTitle;

  /// Under a renewal's title: what Apple charged, and how many shared it
  /// last time.
  String passSplitAskLine(PassSplitAsk ask) {
    final charged = amount(ask.amountCents);
    return ask.lastPeopleCount > 0
        ? passSplitChargedAgain(charged, ask.lastPeopleCount)
        : passSplitCharged(charged);
  }
}
