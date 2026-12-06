import 'dart:convert';

import '../../money/balance.dart';
import 'crew_group_json.dart';
import 'event_json.dart';
import 'money_overview_json.dart';
import 'saved_plans.dart';

/// [SavedPlans] as the text kept on the phone, with a version, so a later
/// change to its shape drops the old copies rather than misreading them.
abstract final class SavedPlansJson {
  /// The shape written now. Raise it when the shape changes.
  static const version = 1;

  static String encode(SavedPlans plans) => jsonEncode({
    'version': version,
    'person_id': plans.personId,
    'group_id': plans.groupId,
    'group': CrewGroupJson.toJson(plans.group),
    'has_any_event': plans.hasAnyEvent,
    'upcoming': [
      for (final summary in plans.upcoming)
        EventJson.eventSummaryToJson(summary),
    ],
    'money': switch (plans.money) {
      final MoneyOverview money => MoneyOverviewJson.toJson(money),
      null => null,
    },
    'saved_at': plans.savedAt.toIso8601String(),
  });

  /// The plans [encode] wrote as [text], or null for anything else: an
  /// older or newer version, or a value that is broken. Never throws.
  static SavedPlans? decode(String text) {
    try {
      final json = jsonDecode(text) as Map<String, dynamic>;
      if (json['version'] != version) return null;
      return SavedPlans(
        personId: json['person_id'] as String,
        groupId: json['group_id'] as String,
        group: CrewGroupJson.fromJson(json['group'] as Map<String, dynamic>),
        hasAnyEvent: json['has_any_event'] as bool,
        upcoming: [
          for (final summary in json['upcoming'] as List<dynamic>)
            EventJson.eventSummaryFromJson(summary as Map<String, dynamic>),
        ],
        money: switch (json['money']) {
          final Map<String, dynamic> money => MoneyOverviewJson.fromJson(money),
          _ => null,
        },
        savedAt: DateTime.parse(json['saved_at'] as String),
      );
    } catch (_) {
      // A broken value of any kind reads as none: a bad type, a bad date,
      // a day that fails its own check. Home goes on without it.
      return null;
    }
  }
}
