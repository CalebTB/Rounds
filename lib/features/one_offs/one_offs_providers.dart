import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/state/no_retry.dart';
import 'event_person.dart';
import 'one_offs_repository.dart';
import 'supabase_one_offs_repository.dart';

/// What the one-offs are read and changed through (Sprint 17).
final oneOffsRepositoryProvider = Provider<OneOffsRepository>(
  (ref) => SupabaseOneOffsRepository(Supabase.instance.client),
);

/// Everyone on an event, by the event's id (`event_people`): the host
/// first, then members who answered, then guests. Read again on a pull
/// down.
final eventPeopleProvider = FutureProvider.autoDispose
    .family<List<EventPerson>, String>(
      (ref, eventId) =>
          ref.watch(oneOffsRepositoryProvider).eventPeople(eventId),
      retry: noAutomaticRetry,
    );
