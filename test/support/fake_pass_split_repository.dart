import 'dart:async';

import 'package:rounds/features/pass_split/pass_cost.dart';
import 'package:rounds/features/pass_split/pass_split_ask.dart';
import 'package:rounds/features/pass_split/pass_split_repository.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';

/// What one person paid for their groups' Rounds+, in memory, as the
/// server keeps it (plus-3): [charge] adds what Apple charged, and
/// splitting, undoing and Not this time change it as the server's
/// functions do, by the same rules a phone can meet.
///
/// Only [buyerId], or whoever [caller] says is signed in when it charged,
/// gets an answer. [failure] makes every call fail with it, and
/// [splitFailure] only a split; while [hold] is set every call waits on it.
/// It records each split sent in [sent], each taken back in [undone] and
/// each ask closed in [closed].
class FakePassSplitRepository implements PassSplitRepository {
  FakePassSplitRepository({String? Function()? caller})
    : _caller = caller ?? (() => null);

  final String? Function() _caller;
  final _costs = <String, PassCost>{};
  final _asks = <PassSplitAsk>[];

  /// The groups whose cost was read, in order.
  final reads = <String>[];
  int askReads = 0;

  final sent = <Map<String, int>>[];
  final undone = <String>[];
  final closed = <String>[];

  PassSplitFailureKind? failure;
  PassSplitFailureKind? splitFailure;
  Completer<void>? hold;
  int _charges = 0;
  int _expenses = 0;

  /// Apple charges [buyerId] for the Rounds+ of [groupId]. With [renewal]
  /// it is asked about on Home, after a last time shared by [last] (still
  /// in the group) out of [lastCount].
  PassCost charge(
    String groupId, {
    required String buyerId,
    int amountCents = 2499,
    PassPlan plan = PassPlan.yearly,
    bool renewal = false,
    DateTime? chargedAt,
    List<String> last = const [],
    int? lastCount,
  }) {
    final chargeId = 'charge-${++_charges}';
    _asks.removeWhere((ask) => ask.groupId == groupId);
    _asks.insert(
      0,
      PassSplitAsk(
        chargeId: chargeId,
        groupId: groupId,
        plan: plan,
        amountCents: amountCents,
        chargedAt: chargedAt ?? DateTime.utc(2026, 11, 28, 15),
        renewal: renewal,
        lastPersonIds: last,
        lastPeopleCount: lastCount ?? last.length,
      ),
    );
    return _costs[groupId] = PassCost(
      chargeId: chargeId,
      buyerId: buyerId,
      plan: plan,
      amountCents: amountCents,
      state: PassCostState.open,
    );
  }

  /// The buyer of [groupId]'s Rounds+ splits it as [amounts] on another
  /// phone. Returns the cost's id.
  String splitElsewhere(String groupId, Map<String, int> amounts) {
    final cost = _costs[groupId]!;
    _asks.removeWhere((ask) => ask.chargeId == cost.chargeId);
    final expenseId = 'pass-cost-${++_expenses}';
    _costs[groupId] = cost.splitAs(expenseId, amounts);
    return expenseId;
  }

  /// [personId] pays their share of [groupId]'s split.
  void paid(String groupId, String personId) {
    final cost = _costs[groupId]!;
    _costs[groupId] = _with(cost, [
      for (final share in cost.shares)
        PassShare(
          personId: share.personId,
          amountCents: share.amountCents,
          paid: share.paid || share.personId == personId,
        ),
    ]);
  }

  /// The charge of [groupId] can't be split any more: it was refunded.
  void refund(String groupId) {
    final cost = _costs[groupId]!;
    _asks.removeWhere((ask) => ask.groupId == groupId);
    _costs[groupId] = PassCost(
      chargeId: cost.chargeId,
      buyerId: cost.buyerId,
      plan: cost.plan,
      amountCents: cost.amountCents,
      state: PassCostState.closed,
    );
  }

  /// [groupId]'s cost as the server has it.
  PassCost? costNow(String groupId) => _costs[groupId];

  static PassCost _with(PassCost cost, List<PassShare> shares) => PassCost(
    chargeId: cost.chargeId,
    buyerId: cost.buyerId,
    plan: cost.plan,
    amountCents: cost.amountCents,
    state: PassCostState.split,
    expenseId: cost.expenseId,
    canUnsplit: shares.every(
      (share) => !share.paid || share.personId == cost.buyerId,
    ),
    shares: shares,
  );

  bool _mine(PassCost cost) => cost.buyerId == _caller();

  Future<void> _ready() async {
    await hold?.future;
    final kind = failure;
    if (kind != null) throw PassSplitFailure(kind);
  }

  (String, PassCost) _charge(String chargeId) {
    for (final MapEntry(:key, :value) in _costs.entries) {
      if (value.chargeId == chargeId && _mine(value)) return (key, value);
    }
    throw const PassSplitFailure(PassSplitFailureKind.notFound);
  }

  @override
  Future<PassCost?> cost(String groupId) async {
    reads.add(groupId);
    await _ready();
    final cost = _costs[groupId];
    return cost != null && _mine(cost) ? cost : null;
  }

  @override
  Future<String?> groupOfCost(String expenseId) async {
    await _ready();
    for (final MapEntry(:key, :value) in _costs.entries) {
      if (value.expenseId == expenseId) return key;
    }
    return null;
  }

  @override
  Future<List<PassSplitAsk>> asks() async {
    askReads++;
    await _ready();
    return [
      for (final ask in _asks)
        if (_mine(_costs[ask.groupId]!)) ask,
    ];
  }

  @override
  Future<String> split(String chargeId, Map<String, int> amounts) async {
    await _ready();
    final refused = splitFailure;
    if (refused != null) throw PassSplitFailure(refused);
    final (groupId, cost) = _charge(chargeId);
    if (cost.isSplit) {
      throw const PassSplitFailure(PassSplitFailureKind.alreadySplit);
    }
    if (!cost.isOpen) throw const PassSplitFailure(PassSplitFailureKind.closed);
    final total = amounts.values.fold(0, (sum, cents) => sum + cents);
    if (total != cost.amountCents || amounts.values.any((c) => c < 1)) {
      throw const PassSplitFailure(PassSplitFailureKind.refused);
    }
    sent.add(amounts);
    return splitElsewhere(groupId, amounts);
  }

  @override
  Future<void> unsplit(String chargeId) async {
    await _ready();
    final (groupId, cost) = _charge(chargeId);
    if (!cost.isSplit) {
      throw const PassSplitFailure(PassSplitFailureKind.notSplit);
    }
    if (!cost.canUnsplit) {
      throw const PassSplitFailure(PassSplitFailureKind.sharePaid);
    }
    undone.add(chargeId);
    _costs[groupId] = cost.unsplit();
  }

  @override
  Future<void> closeAsk(String chargeId) async {
    await _ready();
    closed.add(chargeId);
    _asks.removeWhere((ask) => ask.chargeId == chargeId);
  }
}
