import 'balance.dart';
import 'balance_side.dart';
import 'expense.dart';
import 'pay_links.dart';

/// Reads the money server's rows into the app's models. Each throws a
/// [FormatException] or a [TypeError] for a row it can't read.

DateTime _moment(Object? value) => DateTime.parse(value! as String).toUtc();

DateTime? _maybeMoment(Object? value) => value == null ? null : _moment(value);

int _cents(Object? value) => (value! as num).toInt();

/// A row of `money_balances`.
Balance balanceFromRow(Map<String, dynamic> row) => Balance(
  personId: row['person_id'] as String,
  name: row['display_name'] as String,
  youOweCents: _cents(row['i_owe_cents']),
  owedToYouCents: _cents(row['they_owe_cents']),
  nudgedAt: _maybeMoment(row['nudged_at']),
);

/// A row of `balance_items`.
BalanceItem balanceItemFromRow(Map<String, dynamic> row) => BalanceItem(
  expenseId: row['expense_id'] as String,
  eventId: row['event_id'] as String,
  eventTitle: row['event_title'] as String,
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
  eventId: row['event_id'] as String,
  eventTitle: row['event_title'] as String,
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
/// and the [shares] read beside it.
Expense expenseFromRow(
  Map<String, dynamic> row, {
  required List<ExpenseShare> shares,
}) => Expense(
  id: row['id'] as String,
  eventId: row['event_id'] as String,
  eventTitle: (row['events'] as Map)['title'] as String,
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
