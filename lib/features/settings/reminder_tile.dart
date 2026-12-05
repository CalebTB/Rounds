import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// One reminder time on Settings (MvpSettings): a pill tile at least
/// `tap-min` tall, its [label] in `callout-strong`, centred, `space-2` in
/// from the sides; `text-muted` on `surface` with a `fill` ring until
/// picked, then `on-plum` on `plum` with the tick before the words, `space-1`
/// apart (Motion 19 · Tile pick: more than one can be picked, so each fills
/// and ticks on its own and nothing empties).
///
/// Unpicked, the tick takes no room, so the words sit in the middle as the
/// board draws them; picked, the tick and words are centred together, the
/// words sliding over as the tick pops in (Caleb, Dec 5).
class ReminderTile extends StatelessWidget {
  const ReminderTile({
    super.key,
    required this.label,
    required this.picked,
    required this.onTap,
  });

  final String label;
  final bool picked;

  /// Null while it can't be changed, offline.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppPickTile(
      picked: picked,
      pill: true,
      onTap: onTap,
      builder: (context, ink) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TileTick(
                picked: picked,
                color: ink.ink,
                keepsRoom: false,
                gap: AppSpacing.space1,
              ),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.calloutStrong.copyWith(color: ink.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
