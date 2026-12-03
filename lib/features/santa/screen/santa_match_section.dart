import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../models/santa_match.dart';
import '../widgets/match_card.dart';
import '../widgets/match_card_controller.dart';
import '../widgets/revealed_match.dart';
import 'santa_people.dart';
import 'their_wish_list.dart';

/// Your match, after the draw (MvpSantaMatch, MvpSantaRevealed): the
/// match card, hidden until you tap it (Motion 8), and your match's wish
/// list under it, which shows only while the card does.
///
/// [controller] is the screen's, which hides the card again whenever you
/// leave. With [arrives], when names were drawn while the screen was open,
/// the card rises in (Motion 24). A match who has left the group keeps
/// their match (Sprint 3 note, decision 5) but their name can't be read:
/// they show as "Someone who left", never as an error, over "Their wish
/// list".
class SantaMatchSection extends StatelessWidget {
  const SantaMatchSection({
    super.key,
    required this.match,
    required this.people,
    required this.controller,
    this.arrives = false,
  });

  final SantaMatch match;
  final SantaPeople people;
  final MatchCardController controller;
  final bool arrives;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final face = people.faceOf(match.receiverId);
    final name = face?.name ?? match.name;
    final AvatarPerson person =
        face ??
        (
          name: name ?? strings.santaSomeoneWhoLeft,
          color: AvatarColor.lavender,
          photo: null,
          id: null,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        MatchCard(
          controller: controller,
          arrives: arrives,
          revealed: (context, landing) =>
              RevealedMatch(person: person, landing: landing),
        ),
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) => TheirWishList(
            name: name,
            wish: match.wish,
            revealed: controller.revealed,
          ),
        ),
      ],
    );
  }
}
