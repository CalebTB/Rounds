import 'package:supabase_flutter/supabase_flutter.dart';

import '../plus/pass/group_pass.dart';
import 'pass_cost.dart';
import 'pass_split_ask.dart';
import 'pass_split_repository.dart';

/// Splitting what Rounds+ cost on Supabase: the server functions of plus-3
/// Parts A and N, and the split's shares, whose access rules give them to
/// whoever may see the cost.
class SupabasePassSplitRepository implements PassSplitRepository {
  const SupabasePassSplitRepository(
    this._client, {
    required String? Function() personId,
  }) : _personId = personId;

  final SupabaseClient _client;

  /// Who is signed in.
  final String? Function() _personId;

  @override
  Future<PassCost?> cost(String groupId) => _call(() async {
    final me = _personId();
    if (me == null) {
      throw const PassSplitFailure(PassSplitFailureKind.notFound);
    }
    final answer = await _client.rpc<Map<String, dynamic>?>(
      'pass_cost',
      params: {'target_group_id': groupId},
    );
    if (answer == null) return null;
    final expenseId = answer['expense_id'] as String?;
    final shares = expenseId == null
        ? const <Map<String, dynamic>>[]
        : await _client
              .from('expense_shares')
              .select('user_id, amount_cents, paid_at')
              .eq('expense_id', expenseId);
    return PassCost(
      chargeId: answer['charge_id'] as String,
      buyerId: me,
      plan: _named(PassPlan.values, answer['plan']),
      amountCents: answer['amount_cents'] as int,
      state: _named(PassCostState.values, answer['state']),
      expenseId: expenseId,
      canUnsplit: answer['can_unsplit'] as bool? ?? false,
      shares: [
        for (final share in shares)
          PassShare(
            personId: share['user_id'] as String,
            amountCents: share['amount_cents'] as int,
            paid: share['paid_at'] != null,
          ),
      ],
    );
  });

  @override
  Future<String?> groupOfCost(String expenseId) => _call(() async {
    final rows = await _client
        .from('expenses')
        .select('group_id')
        .eq('id', expenseId)
        .limit(1);
    return rows.isEmpty ? null : rows.single['group_id'] as String?;
  });

  @override
  Future<List<PassSplitAsk>> asks() => _call(() async {
    final rows = await _client.rpc<List<dynamic>>('pass_split_asks');
    return [
      for (final row in rows) _ask(Map<String, dynamic>.from(row as Map)),
    ];
  });

  static PassSplitAsk _ask(Map<String, dynamic> row) => PassSplitAsk(
    chargeId: row['charge_id'] as String,
    groupId: row['group_id'] as String,
    plan: _named(PassPlan.values, row['plan']),
    amountCents: row['amount_cents'] as int,
    chargedAt: DateTime.parse(row['charged_at'] as String),
    renewal: row['renewal'] as bool,
    lastPersonIds: [for (final id in row['last_user_ids'] as List) '$id'],
    lastPeopleCount: row['last_people_count'] as int,
  );

  @override
  Future<String> split(String chargeId, Map<String, int> amounts) =>
      _call(() async {
        final expense = await _client.rpc<Map<String, dynamic>>(
          'split_pass_cost',
          params: {
            'charge_id': chargeId,
            'shares': [
              for (final MapEntry(:key, :value) in amounts.entries)
                {'user_id': key, 'amount_cents': value},
            ],
          },
        );
        return expense['id'] as String;
      });

  @override
  Future<void> unsplit(String chargeId) => _call(
    () =>
        _client.rpc<void>('unsplit_pass_cost', params: {'charge_id': chargeId}),
  );

  @override
  Future<void> closeAsk(String chargeId) => _call(
    () => _client.rpc<void>(
      'close_pass_split_ask',
      params: {'charge_id': chargeId},
    ),
  );

  static T _named<T extends Enum>(List<T> values, Object? name) =>
      values.firstWhere(
        (value) => value.name == name,
        orElse: () => throw FormatException('not a $T', name),
      );

  /// Runs a request and turns its error into a [PassSplitFailure]: a
  /// refusal by its code, an answer that can't be read as refused, no
  /// answer as offline.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on PassSplitFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw PassSplitFailure(passSplitFailureKindForCode(error.code));
    } on FormatException {
      throw const PassSplitFailure(PassSplitFailureKind.refused);
    } on TypeError {
      throw const PassSplitFailure(PassSplitFailureKind.refused);
    } on Exception {
      throw const PassSplitFailure(PassSplitFailureKind.offline);
    }
  }
}
