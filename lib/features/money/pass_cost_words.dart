import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/config/app_config.dart';
import '../../l10n/generated/app_localizations.dart';
import '../plus/pass/group_pass.dart';
import 'money_words.dart';
import 'pass_charge.dart';

/// How a Rounds+ pass's cost is worded, in Money, Settle up and the bell
/// (V2PlusMoney, V2PlusCost, V2PlusSettle, V2PlusInbox). The only file that
/// says Rounds+ for one, so all of it is seen only by people in a split.
///
/// The server's own note on such a cost is a stand-in and is never shown:
/// these take its place.
extension PassCostWords on AppLocalizations {
  /// "Rounds+": the cost in a list, and wherever an event's title would be.
  String get passCostName => passCostTitle;

  /// "Rounds+ for The Usuals", or "Rounds+" with no [groupName].
  String passCostNameIn(String? groupName) =>
      groupName == null ? passCostTitle : passCostTitleIn(groupName);

  /// Who paid Apple, and when: "Yearly · You paid Apple on Jan 9", or with
  /// a [payer], "Yearly · Sam paid Apple on Jan 9". The day is this
  /// phone's, with its year when it is in an earlier one than [today]. With
  /// no [charge], only who paid.
  String passCostPaidApple(
    PassCharge? charge, {
    required String? payer,
    required PhoneTimeZone zone,
    required CalendarDay today,
  }) {
    if (charge == null) {
      return payer == null ? passCostYouPaid : passCostTheyPaid(payer);
    }
    final plan = _plan(charge.plan);
    final on = zone.dayOf(charge.chargedAt);
    final day = on.year < today.year
        ? passCostDayWithYear(on.toDateTime())
        : passCostDay(on.toDateTime());
    return payer == null
        ? passCostYouPaidOn(plan, day)
        : passCostTheyPaidOn(plan, payer, day);
  }

  /// How it was shared out, under the amount: "Split evenly between 7 ·
  /// $3.57 each", or "Split between 7" when the shares differ.
  String passCostSplitLine(int count, int eachCents, {required bool evenly}) =>
      evenly
      ? expenseScreenSplit(count, amountWithCents(eachCents))
      : passCostSplit(count);

  /// "Everyone has Rounds+, paid or not."
  String get passCostEveryone => passCostEveryoneHasIt;

  /// Its line in Settle up and Owed to you: "Yearly · $24.99 split 7 ways".
  String passCostShareLine(PassCharge? charge, int cents, int peopleCount) =>
      charge == null
      ? passCostItemLine(peopleCount, amount(cents))
      : settleItemLine(peopleCount, _plan(charge.plan), amount(cents));

  /// Settle up's line under Mark as paid: "You have Rounds+ either way.
  /// Rounds never touches the money."
  String get passCostEitherWay => passCostSettleCaption(AppConfig.appName);

  /// The bell's sentence, around [name]: "Sam split Rounds+ among 7 of you.
  /// Your share is $3.57."
  String passCostInboxLine(String name, int peopleCount, int shareCents) =>
      passCostInbox(peopleCount, name, amount(shareCents));

  String _plan(PassPlan plan) => switch (plan) {
    PassPlan.yearly => passCostYearly,
    PassPlan.monthly => passCostMonthly,
  };
}
