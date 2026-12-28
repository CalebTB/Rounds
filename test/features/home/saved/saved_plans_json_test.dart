// Home's saved plans as text on the phone (Sprint 15): what is written
// reads back the same, a poll and the money included, and anything broken
// or from another version reads as none.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/home/saved/money_overview_json.dart';
import 'package:rounds/features/home/saved/saved_plans_json.dart';
import 'package:rounds/features/money/balance.dart';
import 'package:rounds/features/money/cost_kind.dart';

import '../../../support/saved_plans_kit.dart';

void main() {
  test('plans with an event, a date poll and money read back the same', () {
    final plans = savedPlans(money: savedMoney());
    final back = SavedPlansJson.decode(SavedPlansJson.encode(plans));
    expect(back, plans);
    expect(back!.upcoming.last.poll, plans.upcoming.last.poll);
    expect(back.group.members, plans.group.members);
    expect(back.money, plans.money);
    expect(back.savedAt, plans.savedAt);
  });

  test('a pass\'s cost, on no event, reads back the same; costs saved before '
      'there were any are events\'', () {
    final event = savedMoney().activity.first;
    final pass = ActivityItem(
      expenseId: 'pass',
      kind: CostKind.pass,
      eventId: null,
      eventTitle: null,
      payerId: event.payerId,
      payerName: event.payerName,
      amountCents: 2499,
      note: '',
      createdAt: event.createdAt,
      peopleCount: 7,
      myShareCents: 357,
      myPaidAt: null,
      owedToMeCents: 0,
      unpaidPersonIds: const ['someone'],
    );
    final money = MoneyOverview(balances: const [], activity: [pass, event]);
    final json = MoneyOverviewJson.toJson(money);
    MoneyOverview back() => MoneyOverviewJson.fromJson(
      jsonDecode(jsonEncode(json)) as Map<String, dynamic>,
    );
    expect(back(), money);

    final rows = json['activity']! as List;
    (rows.last as Map).remove('kind');
    expect(back(), money);
  });

  test('plans with no money and a local saved time read back the same', () {
    final plans = savedPlans(savedAt: DateTime(2026, 11, 28, 16, 12));
    expect(SavedPlansJson.decode(SavedPlansJson.encode(plans)), plans);
  });

  test('a broken value reads as none, never throwing', () {
    final good =
        jsonDecode(SavedPlansJson.encode(savedPlans())) as Map<String, dynamic>;
    for (final text in [
      '',
      'not json',
      '[]',
      '{}',
      jsonEncode({...good, 'group': 'oops'}),
      jsonEncode({...good, 'saved_at': 'yesterday'}),
      jsonEncode({...good, 'has_any_event': 'yes'}),
      jsonEncode({
        ...good,
        'upcoming': [
          {'event': 1},
        ],
      }),
    ]) {
      expect(SavedPlansJson.decode(text), isNull, reason: text);
    }
  });

  test('another version reads as none', () {
    final good =
        jsonDecode(SavedPlansJson.encode(savedPlans())) as Map<String, dynamic>;
    for (final version in [null, 0, SavedPlansJson.version + 1]) {
      expect(
        SavedPlansJson.decode(jsonEncode({...good, 'version': version})),
        isNull,
        reason: '$version',
      );
    }
  });
}
