import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/setup/setup_gate.dart';
import '../my_one_offs.dart';
import 'one_off_guest_list_view.dart';

/// A one-off's Guests tab (Sprint 17). Everyone sees who's coming, grouped
/// by answer (V2OneOffGuests, `OneOffGuestListView`); its host also gets
/// the invite link on top, with Copy, Share and a new link, and taps a
/// guest to remove them (V2OneOffHostGuests, V2GuestRemove).
class OneOffGuestsTab extends ConsumerWidget {
  const OneOffGuestsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventId = ref.watch(currentOneOffIdProvider);
    if (eventId == null) return const SizedBox.shrink();
    ref.watch(myOneOffsProvider);
    final hosting =
        ref.read(myOneOffsProvider.notifier).of(eventId)?.isHost ?? false;
    return KeyedSubtree(
      key: ValueKey(eventId),
      child: OneOffGuestListView(eventId: eventId, hosting: hosting),
    );
  }
}
