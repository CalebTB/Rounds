import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../crew/crew_group.dart';
import '../crew/crew_providers.dart';
import '../one_offs/one_off_crew.dart';
import '../one_offs/one_offs_providers.dart';
import 'money_scope.dart';

/// Whom money screens name and colour (Sprint 17): in a group, its
/// members; inside a one-off, its people with accounts, those its costs
/// are split among. Null with no [scope].
///
/// Watch or read what it returns: `ref.watch(moneyCrewOf(scope)!)`.
ProviderListenable<AsyncValue<CrewGroup>>? moneyCrewOf(MoneyScope? scope) {
  final eventId = scope?.eventId;
  if (eventId != null) return oneOffAccountsCrewProvider(eventId);
  final groupId = scope?.groupId;
  return groupId == null ? null : crewGroupProvider(groupId);
}

/// [moneyCrewOf]'s crew read again, for a pull down.
Future<CrewGroup>? refreshMoneyCrew(WidgetRef ref, MoneyScope? scope) {
  final eventId = scope?.eventId;
  if (eventId != null) {
    ref.invalidate(eventPeopleProvider(eventId));
    return ref.refresh(oneOffAccountsCrewProvider(eventId).future);
  }
  final groupId = scope?.groupId;
  return groupId == null
      ? null
      : ref.refresh(crewGroupProvider(groupId).future);
}

/// Reads [moneyCrewOf]'s crew again, after it failed.
void retryMoneyCrew(WidgetRef ref, MoneyScope? scope) {
  final eventId = scope?.eventId;
  if (eventId != null) {
    ref
      ..invalidate(eventPeopleProvider(eventId))
      ..invalidate(oneOffAccountsCrewProvider(eventId));
  } else if (scope?.groupId case final groupId?) {
    ref.invalidate(crewGroupProvider(groupId));
  }
}
