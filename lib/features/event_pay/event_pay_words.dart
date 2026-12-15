import '../../l10n/generated/app_localizations.dart';
import '../money/money_words.dart';
import 'event_dues.dart';

/// The pay sheet's sentences (V2CostPay), every amount with its cents
/// through `MoneyWords`.
extension EventPayWords on AppLocalizations {
  /// The title: "You owe Jordan $15.00" for one person, "You owe $27.00"
  /// for more, each then with their own part.
  String payTitle(List<EventDue> dues, String Function(String) nameOf) {
    if (dues case [final only]) {
      return eventPayTitle(nameOf(only.payerId), amountWithCents(only.cents));
    }
    final total = dues.fold(0, (sum, due) => sum + due.cents);
    return eventPayTitleTotal(amountWithCents(total));
  }

  /// The line under the title: "Friendsgiving · Turkey and groceries" for
  /// one cost, the event alone when each cost has its own line.
  String paySubtitle(List<EventDue> dues, String eventTitle) {
    if (dues case [EventDue(shares: [final only])]) {
      return eventPaySubtitle(eventTitle, only.cost.note);
    }
    return eventTitle;
  }

  /// The note Venmo's link carries for [due]: each cost's note once,
  /// joined as Settle up joins them ("Turkey, Wine").
  String payNoteFor(EventDue due) {
    final notes = <String>[];
    for (final share in due.shares) {
      if (!notes.contains(share.cost.note)) notes.add(share.cost.note);
    }
    return notes.reversed
        .skip(1)
        .fold(notes.last, (rest, note) => settlePayNoteJoin(note, rest));
  }
}
