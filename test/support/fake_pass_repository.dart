import 'dart:async';

import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/pass/paid_group.dart';
import 'package:rounds/features/plus/pass/pass_failure.dart';
import 'package:rounds/features/plus/pass/pass_purchase.dart';
import 'package:rounds/features/plus/pass/pass_repository.dart';

/// Groups' passes in memory, as the server gives them: [GroupPass.never]
/// for every group but those in [byGroup].
///
/// It records every read in [reads], every purchase started in [started]
/// and every test pass in [testPasses]. With [failure] set every call
/// throws it; while [hold] is set every call waits on it.
/// [purchaseFailure] fails [startPurchase] alone, as alreadyOn and noSlot
/// do.
class FakePassRepository implements PassRepository {
  final byGroup = <String, GroupPass>{};
  List<PaidGroup> paid = const [];
  PassFailure? failure;
  PassFailure? purchaseFailure;
  Completer<void>? hold;

  /// Called once a test pass is made, so a test can turn the group's
  /// limits on as the server would.
  void Function(String groupId, PassState state)? onTestPass;

  final reads = <String>[];
  final started = <String>[];
  final testPasses = <({String groupId, PassState state})>[];

  @override
  Future<GroupPass> pass(String groupId) async {
    reads.add(groupId);
    await _answer();
    return byGroup[groupId] ?? GroupPass.never;
  }

  @override
  Future<PassPurchase> startPurchase(String groupId) async {
    started.add(groupId);
    await _answer();
    final refused = purchaseFailure;
    if (refused != null) throw refused;
    return (
      token: 'token-$groupId',
      yearlyId: 'plus.1.yearly',
      monthlyId: 'plus.1.monthly',
    );
  }

  @override
  Future<void> setTestPass(String groupId, PassState state) async {
    testPasses.add((groupId: groupId, state: state));
    await _answer();
    byGroup[groupId] = state == PassState.none
        ? GroupPass.never
        : GroupPass(
            state: state,
            plan: PassPlan.yearly,
            isBuyer: true,
            buyerInGroup: true,
            renews: state != PassState.lapsed,
            test: true,
          );
    onTestPass?.call(groupId, state);
  }

  @override
  Future<List<PaidGroup>> paidGroups() async {
    await _answer();
    return paid;
  }

  Future<void> _answer() async {
    await hold?.future;
    final thrown = failure;
    if (thrown != null) throw thrown;
  }
}
