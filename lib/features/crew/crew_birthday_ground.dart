import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';

/// The ground of a tile on the Crew tab's Birthdays strip (MvpCrew's
/// compact tiles, Dec 8): `radius-md`, `space-2` above and below and
/// `space-3` at the sides. The next birthday fills `sunny-tint` with no
/// edge; the others are `surface` with the `outline` edge, as a card is.
class CrewBirthdayGround extends StatelessWidget {
  const CrewBirthdayGround({
    super.key,
    required this.soonest,
    required this.child,
  });

  /// Whether it is the next birthday to come, or on the same day as it.
  final bool soonest;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: soonest ? c.sunnyTint : c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        border: soonest ? null : Border.all(color: c.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space3,
          vertical: AppSpacing.space2,
        ),
        child: child,
      ),
    );
  }
}
