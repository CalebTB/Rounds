import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../santa/models/santa_answer.dart';
import '../santa/models/santa_detail.dart';
import '../santa/state/santa_answer_controller.dart';
import 'santa_event_card.dart';

/// Where the Secret Santa card sits on the event page: above Who's coming,
/// with `space-3` under it (Sprint 16.6, decision 9). It shows once you're
/// in, and always to the host, who sets the gift limit and draws names on
/// its screen; to anyone else it isn't there. Saying I'm in under the RSVP
/// unfolds it and Not this year folds it away, as Motion 5 opens "Bringing
/// anyone?"; with Reduce Motion on, `Unfold`'s fast crossfade. Until the
/// Secret Santa has loaded it takes no room.
class SantaEventSlot extends ConsumerWidget {
  const SantaEventSlot({super.key, required this.eventId});

  final String eventId;

  /// Whether the card shows for [detail]: you're in, or you're the host.
  static bool showsFor(SantaDetail? detail) =>
      detail != null &&
      (detail.isHost || detail.myAnswer == SantaAnswer.joined);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(shownSantaProvider(eventId)).value;
    return Unfold(
      open: showsFor(detail),
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.space3),
        child: SantaEventCard(eventId: eventId),
      ),
    );
  }
}
