import '../../money/balance.dart';
import '../../money/cost_kind.dart';

/// Balances' money overview as JSON, for the saved plans on the phone:
/// everyone with something unpaid either way, and the costs that name the
/// event on each row.
///
/// Reading throws a [FormatException] or a [TypeError] for anything
/// [toJson] didn't write.
abstract final class MoneyOverviewJson {
  static Map<String, Object?> toJson(MoneyOverview overview) => {
    'balances': [for (final b in overview.balances) _balanceToJson(b)],
    'activity': [for (final item in overview.activity) _itemToJson(item)],
  };

  static MoneyOverview fromJson(Map<String, dynamic> json) => MoneyOverview(
    balances: [
      for (final b in json['balances'] as List<dynamic>)
        _balanceFromJson(b as Map<String, dynamic>),
    ],
    activity: [
      for (final item in json['activity'] as List<dynamic>)
        _itemFromJson(item as Map<String, dynamic>),
    ],
  );

  static Map<String, Object?> _balanceToJson(Balance balance) => {
    'person_id': balance.personId,
    'name': balance.name,
    'you_owe': balance.youOweCents,
    'owed_to_you': balance.owedToYouCents,
    'nudged_at': balance.nudgedAt?.toIso8601String(),
  };

  static Balance _balanceFromJson(Map<String, dynamic> json) => Balance(
    personId: json['person_id'] as String,
    name: json['name'] as String,
    youOweCents: json['you_owe'] as int,
    owedToYouCents: json['owed_to_you'] as int,
    nudgedAt: _maybeTime(json['nudged_at']),
  );

  static Map<String, Object?> _itemToJson(ActivityItem item) => {
    'expense_id': item.expenseId,
    'kind': item.kind.name,
    'event_id': item.eventId,
    'event_title': item.eventTitle,
    'payer_id': item.payerId,
    'payer_name': item.payerName,
    'amount': item.amountCents,
    'note': item.note,
    'created_at': item.createdAt.toIso8601String(),
    'people': item.peopleCount,
    'my_share': item.myShareCents,
    'my_paid_at': item.myPaidAt?.toIso8601String(),
    'owed_to_me': item.owedToMeCents,
    'unpaid_ids': item.unpaidPersonIds,
  };

  static ActivityItem _itemFromJson(Map<String, dynamic> json) => ActivityItem(
    expenseId: json['expense_id'] as String,
    kind: CostKind.fromServer(json['kind'] as String?),
    eventId: json['event_id'] as String?,
    eventTitle: json['event_title'] as String?,
    payerId: json['payer_id'] as String,
    payerName: json['payer_name'] as String,
    amountCents: json['amount'] as int,
    note: json['note'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    peopleCount: json['people'] as int,
    myShareCents: json['my_share'] as int?,
    myPaidAt: _maybeTime(json['my_paid_at']),
    owedToMeCents: json['owed_to_me'] as int,
    unpaidPersonIds: [
      for (final id in json['unpaid_ids'] as List<dynamic>) id as String,
    ],
  );

  static DateTime? _maybeTime(Object? text) => switch (text) {
    final String at => DateTime.parse(at),
    _ => null,
  };
}
