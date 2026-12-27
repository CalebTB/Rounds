import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import 'place_matches_list.dart';
import 'recent_place.dart';
import 'recent_places_list.dart';
import 'recent_places_section.dart';

/// The places under the Where sheet's fields: the group's recent places
/// (`RecentPlacesSection`), and over them, once something is [typed] in
/// the place's name, what it matches (`PlaceMatchesList`).
///
/// One fades out as the other fades in, in `durationFast` (Motion 78,
/// "Recent places turn into matches"), and the recent places keep their
/// room under the matches, so the sheet's top doesn't move while someone
/// types. Only when more places match than fit that room does it grow.
class WherePlaces extends StatelessWidget {
  const WherePlaces({
    super.key,
    required this.list,
    required this.typed,
    required this.onUseOwn,
    required this.onPick,
  });

  final RecentPlacesList list;

  /// What is typed in the place's name while it has the keyboard,
  /// trimmed; empty to show the recent places.
  final String typed;
  final VoidCallback onUseOwn;
  final ValueChanged<RecentPlace> onPick;

  @override
  Widget build(BuildContext context) {
    final matching = typed.isNotEmpty;
    final fade = MotionPlan.fade;
    return ListenableBuilder(
      listenable: list,
      builder: (context, _) => Stack(
        alignment: AlignmentDirectional.topStart,
        fit: StackFit.passthrough,
        children: [
          // Still laid out under the matches, unseen and out of reach.
          IgnorePointer(
            ignoring: matching,
            child: ExcludeSemantics(
              excluding: matching,
              child: ExcludeFocus(
                excluding: matching,
                child: KeptOpacity(
                  opacity: matching ? 0 : 1,
                  duration: fade.duration,
                  curve: fade.curve,
                  child: RecentPlacesSection(list: list, onPick: onPick),
                ),
              ),
            ),
          ),
          KeptSwitcher(
            duration: fade.duration,
            switchInCurve: fade.curve,
            switchOutCurve: fade.curve,
            layoutBuilder: (current, previous) => Stack(
              alignment: AlignmentDirectional.topStart,
              fit: StackFit.passthrough,
              children: [...previous, ?current],
            ),
            child: matching
                ? PlaceMatchesList(
                    key: const ValueKey('matches'),
                    typed: typed,
                    matches: list.matching(typed),
                    onUseOwn: onUseOwn,
                    onPick: onPick,
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
