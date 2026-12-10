import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/setup/setup_gate.dart';
import '../../event/event_screen.dart';

/// A one-off's Event tab (V2OneOffInside, Sprint 17): the event page of
/// the one-off picked, as its tab's root. See all under Who's coming
/// switches to Guests, and the Costs card to Money.
class OneOffEventTab extends ConsumerWidget {
  const OneOffEventTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventId = ref.watch(currentOneOffIdProvider);
    if (eventId == null) return const SizedBox.shrink();
    return EventScreen(key: ValueKey(eventId), eventId: eventId, asTab: true);
  }
}
