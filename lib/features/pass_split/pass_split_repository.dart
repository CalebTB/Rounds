import 'pass_cost.dart';
import 'pass_split_ask.dart';

export 'pass_split_failure.dart';

/// Splitting what Rounds+ cost, on the server (plus-3). Only this knows its
/// functions.
///
/// Every method throws a `PassSplitFailure` when it doesn't work.
abstract interface class PassSplitRepository {
  /// What the signed-in person last paid for the Rounds+ of the group with
  /// [groupId], and its split. Null for anyone who paid nothing.
  Future<PassCost?> cost(String groupId);

  /// The group whose Rounds+ the cost with [expenseId] shares out, or null
  /// when it is an event's cost, or can't be seen.
  Future<String?> groupOfCost(String expenseId);

  /// The signed-in person's charges they haven't answered about, the newest
  /// first.
  Future<List<PassSplitAsk>> asks();

  /// Shares the charge out as [amounts] says, in whole cents by person:
  /// they come to what Apple charged. Returns the new cost's id. It closes
  /// the ask and tells everyone in it but the buyer.
  Future<String> split(String chargeId, Map<String, int> amounts);

  /// Takes the split back, while nobody but the buyer has paid.
  Future<void> unsplit(String chargeId);

  /// Not this time: the charge isn't asked about again. Closing it twice
  /// changes nothing.
  Future<void> closeAsk(String chargeId);
}
