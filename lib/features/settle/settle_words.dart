import '../../core/config/app_config.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/balance.dart';
import '../money/balance_side.dart';
import '../money/cost_kind.dart';
import '../money/money_words.dart';
import '../money/paid_mark.dart';
import '../money/pass_cost_words.dart';
import '../money/pay_links.dart';

/// Settle up's and Owed to you's sentences, put together from the strings
/// file.
extension SettleWords on AppLocalizations {
  /// What a share is for: the cost's note, or for a pass's, "Rounds+ for
  /// The Usuals" ([groupName]).
  String itemTitle(BalanceItem item, String? groupName) => switch (item.kind) {
    CostKind.event => item.note,
    CostKind.pass => passCostNameIn(groupName),
  };

  /// A share's second line: "Cabin weekend · $108 split 6 ways", or for a
  /// pass's, "Yearly · $24.99 split 7 ways".
  String itemLine(BalanceItem item) => switch (item.kind) {
    CostKind.event => settleItemLine(
      item.peopleCount,
      item.eventTitle!,
      amount(item.expenseCents),
    ),
    CostKind.pass => passCostShareLine(
      item.passCharge,
      item.expenseCents,
      item.peopleCount,
    ),
  };

  /// The events a mark was on, for the Paid line: one by name, two joined
  /// ("Cabin weekend and Pizza night"), more as a count ("3 events"). A
  /// pass's costs count as one more, "Rounds+", and the count is then "3
  /// costs".
  String paidEvents(PaidMark mark) {
    final pass = mark.passCount > 0;
    final titles = [...mark.eventTitles, if (pass) passCostName];
    return switch (titles) {
      [final only] => only,
      [final first, final second] => settlePaidEventsTwo(first, second),
      _ when pass => passCostPaidMore(titles.length),
      _ => settlePaidEventsMore(titles.length),
    };
  }

  /// The Paid state's line under the heading (MvpSettlePaid), worded for
  /// the side that was marked.
  String paidLine(PaidMark mark, String name) => switch (mark.side) {
    BalanceSide.youOwe => settlePaidLine(
      amount(mark.amountCents),
      paidEvents(mark),
      name,
    ),
    BalanceSide.owedToYou => owedPaidLine(
      amount(mark.amountCents),
      name,
      paidEvents(mark),
    ),
  };

  /// The heading once [side] is square with [name]: all square, unless
  /// [otherSideOwed], when only this side is.
  String squareTitle(
    BalanceSide side,
    String name, {
    required bool otherSideOwed,
  }) {
    if (!otherSideOwed) return settlePaidTitle(name);
    return switch (side) {
      BalanceSide.youOwe => settlePaidStillOwedTitle(name),
      BalanceSide.owedToYou => owedPaidTitleStillOwed(name),
    };
  }

  /// The note Venmo's link carries: the one share's note, or each share's
  /// in turn ("Cabin + groceries, Pizza"), each once. A pass's is
  /// "Rounds+".
  String payNote(List<BalanceItem> items) {
    final notes = <String>[];
    for (final item in items) {
      final note = itemTitle(item, null);
      if (!notes.contains(note)) notes.add(note);
    }
    if (notes.isEmpty) return '';
    return notes.reversed
        .skip(1)
        .fold(notes.last, (rest, note) => settlePayNoteJoin(note, rest));
  }

  /// Settle up's line under Mark as paid (MvpSettle), for the links
  /// [name] gave: Venmo and Cash App open, Zelle only is copied, and with
  /// none they pay their own way.
  String settleCaption(PayLinks links, int cents, String name) {
    final app = AppConfig.appName;
    final total = amount(cents);
    final venmo = links.venmo != null;
    final cashApp = links.cashApp != null;
    if (venmo && cashApp) return settleCaptionBoth(total, name, app);
    if (venmo) return settleCaptionOne(settlePayVenmo, total, name, app);
    if (cashApp) return settleCaptionOne(settlePayCashApp, total, name, app);
    // Zelle has Copy, not Open: send it from the bank app.
    if (links.zelle != null) return settleCaptionZelle(total, name, app);
    return settleCaptionNone(name, app);
  }
}
