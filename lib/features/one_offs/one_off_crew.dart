import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/no_retry.dart';
import '../crew/crew_group.dart';
import '../events/events_providers.dart';
import 'event_person.dart';
import 'one_offs_providers.dart';

/// The people on a one-off, as the event page reads a group's members
/// (Sprint 17): its host, every guest who claimed their row, and the
/// guests who answered on the web only, each of those by their guest
/// row's id (`EventPerson.key`), from [people]. Named after the event's
/// [title]; its owner is the host.
CrewGroup oneOffCrew({
  required String eventId,
  required String title,
  required List<EventPerson> people,
}) {
  final host = people.where((person) => person.isHost).firstOrNull;
  return CrewGroup(
    id: eventId,
    name: title,
    ownerId: host?.userId ?? '',
    members: [
      for (final (place, person) in people.indexed)
        CrewMember.onEvent(
          id: person.key,
          firstName: person.displayName,
          joinOrder: place,
          role: person.isHost ? CrewRole.owner : CrewRole.member,
        ),
    ],
  );
}

/// The one-off with event id's people, as a [CrewGroup] for
/// the event page, from `event_people` and the event's title.
final oneOffCrewProvider = FutureProvider.autoDispose.family<CrewGroup, String>(
  (ref, eventId) async {
    // One after the other, so a failure keeps its own type.
    final people = await ref.watch(eventPeopleProvider(eventId).future);
    final detail = await ref.watch(eventDetailProvider(eventId).future);
    return oneOffCrew(
      eventId: eventId,
      title: detail.event.title,
      people: people,
    );
  },
  retry: noAutomaticRetry,
);
