import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../crew/crew_group.dart';
import '../crew/crew_providers.dart';
import 'one_off_crew.dart';
import 'one_offs_providers.dart';

/// Where an event's page reads the people it names (Sprint 17): inside the
/// one-off with [eventId] ([oneOffId]), its people with accounts
/// (`oneOffCrewProvider`); otherwise the members of [groupId], its group.
/// Null with neither.
///
/// Watch or read what it returns: `ref.watch(eventCrewOf(...)!)`.
ProviderListenable<AsyncValue<CrewGroup>>? eventCrewOf({
  required String eventId,
  required String? groupId,
  required String? oneOffId,
}) {
  if (oneOffId == eventId) return oneOffCrewProvider(eventId);
  return groupId == null ? null : crewGroupProvider(groupId);
}

/// [eventCrewOf]'s crew read again, for a pull down: completes when it
/// lands, and throws when it fails.
Future<CrewGroup>? refreshEventCrew(
  WidgetRef ref, {
  required String eventId,
  required String? groupId,
  required String? oneOffId,
}) {
  if (oneOffId == eventId) {
    ref.invalidate(eventPeopleProvider(eventId));
    return ref.refresh(oneOffCrewProvider(eventId).future);
  }
  return groupId == null
      ? null
      : ref.refresh(crewGroupProvider(groupId).future);
}

/// Reads [eventCrewOf]'s crew again, after it failed.
void retryEventCrew(
  WidgetRef ref, {
  required String eventId,
  required String? groupId,
  required String? oneOffId,
}) {
  if (oneOffId == eventId) {
    ref
      ..invalidate(eventPeopleProvider(eventId))
      ..invalidate(oneOffCrewProvider(eventId));
  } else if (groupId != null) {
    ref.invalidate(crewGroupProvider(groupId));
  }
}
