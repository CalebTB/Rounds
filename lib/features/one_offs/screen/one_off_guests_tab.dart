import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/setup/setup_gate.dart';
import '../my_one_offs.dart';
import 'one_off_guest_list_view.dart';

/// A one-off's Guests tab (Sprint 17). Everyone but its host sees who's
/// coming, grouped by answer (V2OneOffGuests, `OneOffGuestListView`).
///
/// Its host's view, with the link, Copy, Share, a new link and removing a
/// guest (V2OneOffHostGuests), is built next, in place of [_hostView].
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
      child: hosting ? _hostView(eventId) : _guestView(eventId),
    );
  }

  /// Everyone else's view: the list.
  Widget _guestView(String eventId) => OneOffGuestListView(eventId: eventId);

  /// The host's view. Until it is built, the host sees the list too.
  Widget _hostView(String eventId) => OneOffGuestListView(eventId: eventId);
}
