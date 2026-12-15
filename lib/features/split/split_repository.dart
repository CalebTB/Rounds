import 'split_offer.dart';

export '../money/money_failure.dart';

/// The host's split offers (money-1). Only this knows `my_split_offers`
/// and `close_split_offer`. The split itself is a cost added through
/// `MoneyRepository.addExpense`, as Add expense adds one (Decided 7).
///
/// Every method throws a `MoneyFailure` when it doesn't work, told apart by
/// the server's SQLSTATE alone; no answer at all is `offline`.
abstract interface class SplitRepository {
  /// The signed-in person's open offers, the latest ended first. Only the
  /// host's own come back.
  Future<List<SplitOffer>> offers();

  /// Not this time: closes the offer on [eventId] for good, on every phone.
  /// Closing it again changes nothing.
  ///
  /// Throws notFound when the caller doesn't host it or can't see it.
  Future<void> closeOffer(String eventId);
}
