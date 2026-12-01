import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock/clock_provider.dart';
import '../../events/events_providers.dart';

/// Whether host setup's Nudge shows for the event with this id: the event
/// is still on, neither cancelled nor over (`ends_at`), as the server asks
/// (`send_nudge`). False until the event has loaded, and when it can't.
///
/// The Secret Santa screen sits on the event's page, which has read the
/// event already (`eventDetailProvider`).
final santaNudgesOnProvider = Provider.autoDispose.family<bool, String>((
  ref,
  eventId,
) {
  final event = ref.watch(eventDetailProvider(eventId)).value?.event;
  if (event == null || event.isCancelled) return false;
  return !event.isPastAt(ref.watch(clockProvider).now());
});
