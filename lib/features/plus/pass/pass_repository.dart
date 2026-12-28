import 'group_pass.dart';
import 'paid_group.dart';
import 'pass_failure.dart';
import 'pass_purchase.dart';

/// What the server knows of groups' Rounds+ passes (plus-1). Every call
/// that doesn't work throws a [PassFailure].
///
/// Nothing here turns Rounds+ on but [setTestPass], and that only on a
/// server whose test switch is on: a real pass comes from what Apple
/// signed.
abstract interface class PassRepository {
  /// [groupId]'s pass, as the signed-in member sees it.
  Future<GroupPass> pass(String groupId);

  /// What Apple's sheet needs for [groupId]. Fails with
  /// [PassFailureKind.alreadyOn] when the group has Rounds+, and with
  /// [PassFailureKind.noSlot] when the person can't pay for one more.
  Future<PassPurchase> startPurchase(String groupId);

  /// Gives [groupId] a test pass in [state], with the signed-in person as
  /// its buyer, or takes it away with [PassState.none]. For trying Rounds+
  /// out with no purchase.
  Future<void> setTestPass(String groupId, PassState state);

  /// The groups the signed-in person pays for whose pass still renews and
  /// hasn't ended, test passes too, the first bought first.
  Future<List<PaidGroup>> paidGroups();
}
