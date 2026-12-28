import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'balance.dart';
import 'balance_side.dart';
import 'expense.dart';
import 'money_repository.dart';
import 'money_rows.dart';
import 'money_scope.dart';
import 'paid_mark.dart';
import 'pass_charge.dart';
import 'pay_links.dart';
import 'supabase_money_changes.dart';

/// Money on Supabase: `expenses` and `expense_shares` read straight through
/// their row-level security, the pay-link columns of `profiles`, and the
/// server functions of Sprint 10's migration (`add_expense`,
/// `update_expense`, `delete_expense`, `mark_paid`, `undo_mark_paid`,
/// `send_balance_nudge`, `set_pay_links`, and the reads `money_balances`,
/// `balance_items`, `money_activity` and `expense_people`, which name people
/// who have since left). The balance and settle-up functions are Sprint
/// 16's per-group overloads, always sent `target_group_id`; the group-less
/// ones are never called. In a group they are asked `with_group_costs` too,
/// so a Rounds+ pass's cost shared out counts beside the events' (plus-3);
/// a one-off has none, and `pass_split_charges` says what each was for.
/// Changes are heard through Realtime
/// (`SupabaseMoneyChanges`).
///
/// Every error is read by its SQLSTATE alone (`moneyFailureKindForCode`);
/// no answer at all is `offline`. Single rows are read as a list of one,
/// never with `.maybeSingle()`, which loses the code.
class SupabaseMoneyRepository implements MoneyRepository {
  SupabaseMoneyRepository(this._client)
    : _changes = SupabaseMoneyChanges(_client);

  final SupabaseClient _client;
  final SupabaseMoneyChanges _changes;

  static const _expenseColumns =
      'id, event_id, payer_id, amount_cents, note, created_at, '
      'events(title)';
  static const _shareColumns = 'user_id, amount_cents, paid_at, marked_by';

  @override
  Future<MoneyOverview> overview(MoneyScope scope) => _call(() async {
    final group = _scope(scope);
    final (balances, activity) = await _both(
      _client.rpc<List<dynamic>>('money_balances', params: group),
      _client.rpc<List<dynamic>>('money_activity', params: group),
    );
    final items = [for (final row in activity) activityFromRow(_map(row))]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return MoneyOverview(
      balances: [for (final row in balances) balanceFromRow(_map(row))],
      activity: items,
    );
  });

  @override
  Future<List<BalanceItem>> balanceItems(String personId, MoneyScope scope) =>
      _call(() async {
        final rows = await _client.rpc<List<dynamic>>(
          'balance_items',
          params: {'person_id': personId, ..._scope(scope)},
        );
        final items = [for (final row in rows) _map(row)];
        final charges = items.any((row) => row['event_id'] == null)
            ? await _passCharges(scope.groupId!)
            : const <String, PassCharge>{};
        return [
          for (final row in items)
            balanceItemFromRow(row, charge: charges[row['expense_id']]),
        ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      });

  @override
  Future<Expense> expense(String expenseId) => _call(() async {
    final (rows, people) = await _both(
      _client
          .from('expenses')
          .select('$_expenseColumns, group_id')
          .eq('id', expenseId)
          .limit(1),
      _client.rpc<List<dynamic>>(
        'expense_people',
        params: {'expense_id': expenseId},
      ),
    );
    if (rows.isEmpty) throw const MoneyFailure(MoneyFailureKind.notFound);
    final row = rows.single;
    return expenseFromRow(
      row,
      shares: [for (final row in people) namedShareFromRow(_map(row))],
      charge: row['event_id'] == null
          ? (await _passCharges(row['group_id'] as String))[expenseId]
          : null,
    );
  });

  /// What Apple charged for, for each of the group's pass costs, by the
  /// cost's id. Asked only when a read holds one.
  Future<Map<String, PassCharge>> _passCharges(String groupId) async =>
      passChargesFromRows(
        await _client.rpc<List<dynamic>>(
          'pass_split_charges',
          params: {'target_group_id': groupId},
        ),
      );

  @override
  Future<List<Expense>> eventCosts(String eventId) => _call(() async {
    final rows = await _client
        .from('expenses')
        .select('$_expenseColumns, expense_shares($_shareColumns)')
        .eq('event_id', eventId)
        .order('created_at', ascending: false)
        .order('id', ascending: true);
    return [
      for (final row in rows)
        expenseFromRow(
          row,
          shares: [
            for (final share in row['expense_shares'] as List)
              shareFromRow(_map(share)),
          ],
        ),
    ];
  });

  @override
  Future<Expense> addExpense({
    required String expenseId,
    required String eventId,
    required int amountCents,
    required String note,
    required Set<String> people,
  }) => _write('add_expense', expenseId, eventId, amountCents, note, people);

  @override
  Future<Expense> changeExpense({
    required String expenseId,
    required String eventId,
    required int amountCents,
    required String note,
    required Set<String> people,
  }) => _write('update_expense', expenseId, eventId, amountCents, note, people);

  /// Adds or changes a cost, then reads it back whole, with its shares.
  Future<Expense> _write(
    String function,
    String expenseId,
    String eventId,
    int amountCents,
    String note,
    Set<String> people,
  ) async {
    await _call(
      () => _client.rpc<Map<String, dynamic>>(
        function,
        params: {
          'expense_id': expenseId,
          'event_id': eventId,
          'amount_cents': amountCents,
          'note': note,
          'people': people.toList(),
        },
      ),
    );
    return expense(expenseId);
  }

  @override
  Future<void> deleteExpense(String expenseId) => _call(
    () =>
        _client.rpc<void>('delete_expense', params: {'expense_id': expenseId}),
  );

  @override
  Future<PaidMark> markPaid(
    String personId,
    BalanceSide side,
    MoneyScope scope,
  ) => _call(() async {
    final answer = await _client.rpc<Map<String, dynamic>>(
      'mark_paid',
      params: {'person_id': personId, 'direction': side.wire, ..._scope(scope)},
    );
    return PaidMark.fromJson(answer, scope);
  });

  @override
  Future<void> undoPaid(PaidMark mark) => _call(
    () => _client.rpc<int>(
      'undo_mark_paid',
      params: {
        'person_id': mark.personId,
        'direction': mark.side.wire,
        'paid_at': mark.paidAt.toIso8601String(),
        ..._scope(mark.scope),
      },
    ),
  );

  @override
  Future<void> nudge(String personId, MoneyScope scope) => _call(
    () => _client.rpc<void>(
      'send_balance_nudge',
      params: {'person_id': personId, ..._scope(scope)},
    ),
  );

  @override
  Future<PayLinks> payLinks(String personId, {String? eventId}) =>
      _call(() async {
        if (eventId != null) return _payLinksOnEvent(personId, eventId);
        return _payLinksOf(personId);
      });

  /// Someone on a one-off, through `event_people`, which gives the pay
  /// links of its accounts to anyone on it (Sprint 17).
  Future<PayLinks> _payLinksOnEvent(String personId, String eventId) async {
    final rows = await _client.rpc<List<dynamic>>(
      'event_people',
      params: {'event_id': eventId},
    );
    for (final row in rows) {
      final person = _map(row);
      if (person['user_id'] == personId) return payLinksFromJson(person);
    }
    throw const MoneyFailure(MoneyFailureKind.notFound);
  }

  /// The money functions' scope: a group with its own costs, or a one-off's
  /// event with no group (Sprint 17).
  static Map<String, Object?> _scope(MoneyScope scope) => {
    'target_group_id': scope.groupId,
    if (scope.eventId != null) 'target_event_id': scope.eventId,
    if (scope.groupId != null) 'with_group_costs': true,
  };

  Future<PayLinks> _payLinksOf(String personId) async {
    final rows = await _client
        .from('profiles')
        .select('venmo, cashapp, zelle')
        .eq('id', personId)
        .limit(1);
    if (rows.isEmpty) throw const MoneyFailure(MoneyFailureKind.notFound);
    return payLinksFromJson(rows.single);
  }

  @override
  Future<PayLinks> setPayLinks(PayLinks links) => _call(() async {
    final saved = await _client.rpc<Map<String, dynamic>>(
      'set_pay_links',
      params: {
        'venmo': links.venmo,
        'cashapp': links.cashApp,
        'zelle': links.zelle,
      },
    );
    return payLinksFromJson(saved);
  });

  @override
  Stream<void> changes() => _changes.all();

  /// Waits for both requests, which run side by side. When either fails,
  /// its own error is thrown on, not the `ParallelWaitError` that wraps it,
  /// so `_call` reads its code like any other.
  static Future<(A, B)> _both<A, B>(Future<A> a, Future<B> b) async {
    try {
      return await (a, b).wait;
    } on ParallelWaitError<(A?, B?), (AsyncError?, AsyncError?)> catch (e) {
      final error = e.errors.$1 ?? e.errors.$2!;
      Error.throwWithStackTrace(error.error, error.stackTrace);
    }
  }

  static Map<String, dynamic> _map(Object? row) =>
      (row! as Map).cast<String, dynamic>();

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on MoneyFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw MoneyFailure(moneyFailureKindForCode(error.code));
    } on FormatException {
      // An answer that can't be read.
      throw const MoneyFailure(MoneyFailureKind.refused);
    } on TypeError {
      throw const MoneyFailure(MoneyFailureKind.refused);
    } on Exception {
      // No answer: no connection, or the request failed on its way.
      throw const MoneyFailure(MoneyFailureKind.offline);
    }
  }
}
