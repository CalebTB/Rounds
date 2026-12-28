import 'balance.dart';
import 'balance_side.dart';
import '../plus/pass/group_pass.dart';
import 'cost_kind.dart';
import 'expense.dart';
import 'pass_charge.dart';
import 'pay_links.dart';

/// Reads the money server's rows into the app's models. Each throws a
/// [FormatException] or a [TypeError] for a row it can't read.

DateTime _moment(Object? value) => DateTime.parse(value! as String).toUtc();

DateTime? _maybeMoment(Object? value) => value == null ? null : _moment(value);

PassPlan _plan(Object? value) => switch (value) {
  'yearly' => PassPlan.yearly,
  'monthly' => PassPlan.monthly,
  _ => throw FormatException('Not a plan', value),
};

int _cents(Object? value) => (value! as num).toInt();

/// A row of `money_balances`.
Balance balanceFromRow(Map<String, dynamic> row) => Balance(
  personId: row['person_id'] as String,
  name: row['display_name'] as String,
  youOweCents: _cents(row['i_owe_cents']),
  owedToYouCents: _cents(row['they_owe_cents']),
  nudgedAt: _maybeMoment(row['nudged_at']),
);

/// `pass_split_charges`' answer: each pass's charge, by its cost's id.
Map<String, PassCharge> passChargesFromRows(List<dynamic> rows) => {
  for (final row in rows.cast<Map<dynamic, dynamic>>())
    row['expense_id'] as String: PassCharge(
      plan: _plan(row['plan']),
      chargedAt: _moment(row['charged_at']),
    ),
};

/// A row of `balance_items`, with its pass's [charge] when it is one's.
BalanceItem balanceItemFromRow(
  Map<String, dynamic> row, {
  PassCharge? charge,
}) => BalanceItem(
  expenseId: row['expense_id'] as String,
  kind: CostKind.fromServer(row['kind'] as String?),
  eventId: row['event_id'] as String?,
  eventTitle: row['event_title'] as String?,
  passCharge: charge,
  note: row['note'] as String,
  expenseCents: _cents(row['expense_cents']),
  peopleCount: _cents(row['people_count']),
  shareCents: _cents(row['share_cents']),
  side: BalanceSide.fromWire(row['direction'] as String),
  createdAt: _moment(row['created_at']),
);

/// A row of `money_activity`.
ActivityItem activityFromRow(Map<String, dynamic> row) => ActivityItem(
  expenseId: row['expense_id'] as String,
  kind: CostKind.fromServer(row['kind'] as String?),
  eventId: row['event_id'] as String?,
  eventTitle: row['event_title'] as String?,
  payerId: row['payer_id'] as String,
  payerName: row['payer_name'] as String,
  amountCents: _cents(row['amount_cents']),
  note: row['note'] as String,
  createdAt: _moment(row['created_at']),
  peopleCount: _cents(row['people_count']),
  myShareCents: (row['my_share_cents'] as num?)?.toInt(),
  myPaidAt: _maybeMoment(row['my_paid_at']),
  owedToMeCents: _cents(row['owed_to_me_cents'] ?? 0),
  unpaidPersonIds: [
    for (final id in (row['unpaid_user_ids'] as List? ?? const []))
      id as String,
  ],
);

/// A row of `expenses`, with its event's title embedded (`events(title)`),
/// and the [shares] read beside it. One with no event is a pass's cost: the
/// server has no other kind (`expenses_group_cost_is_a_charge`), with its
/// [charge].
Expense expenseFromRow(
  Map<String, dynamic> row, {
  required List<ExpenseShare> shares,
  PassCharge? charge,
}) => Expense(
  id: row['id'] as String,
  kind: row['event_id'] == null ? CostKind.pass : CostKind.event,
  eventId: row['event_id'] as String?,
  eventTitle: (row['events'] as Map?)?['title'] as String?,
  passCharge: charge,
  payerId: row['payer_id'] as String,
  amountCents: _cents(row['amount_cents']),
  note: row['note'] as String,
  createdAt: _moment(row['created_at']),
  shares: shares,
);

/// A row of `expense_shares`, read with its ids only.
ExpenseShare shareFromRow(Map<String, dynamic> row) => ExpenseShare(
  personId: row['user_id'] as String,
  amountCents: _cents(row['amount_cents']),
  paidAt: _maybeMoment(row['paid_at']),
  markedBy: row['marked_by'] as String?,
);

/// A row of `expense_people`: a share with the person's first name.
ExpenseShare namedShareFromRow(Map<String, dynamic> row) => ExpenseShare(
  personId: row['user_id'] as String,
  name: row['display_name'] as String?,
  amountCents: _cents(row['amount_cents']),
  paidAt: _maybeMoment(row['paid_at']),
  markedBy: row['marked_by'] as String?,
);

/// `profiles`' pay-link columns, or `set_pay_links`' answer.
PayLinks payLinksFromJson(Map<String, dynamic> json) => PayLinks(
  venmo: _given(json['venmo']),
  cashApp: _given(json['cashapp']),
  zelle: _given(json['zelle']),
);

String? _given(Object? value) {
  final text = value as String?;
  return text == null || text.isEmpty ? null : text;
}
