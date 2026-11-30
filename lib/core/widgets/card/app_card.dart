import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../layout/tap_slop.dart';
import '../motion/pressable.dart';

/// The kinds of card (Card README).
enum AppCardKind {
  /// A card in a list: `radius-md`, `space-3` padding.
  standard,

  /// The one hero on a screen, such as Up next: `radius-lg`, `space-4`.
  hero,

  /// A section of a detail screen: `radius-md`, `space-4`.
  section,
}

/// A `surface` block on the `bg` screen that holds one thing. Flat, no
/// shadow, with the 1px `outline` edge always drawn; the theme decides
/// whether it shows. Never put a card in a card.
///
/// With [onTap] the whole card is the target and presses. With [tapHeard]
/// false the tap isn't put in the semantics tree: what is inside says
/// what it does, as a Home card's words do beside its choices.
///
/// A card is a `TapSlopScope`: a small target in it, such as Home's
/// answer chip, takes taps from its `tap-min` square even past the row it
/// sits in.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.kind = AppCardKind.standard,
    this.onTap,
    this.semanticLabel,
    this.tapHeard = true,
  });

  final Widget child;
  final AppCardKind kind;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool tapHeard;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final card = TapSlopScope(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(
            kind == AppCardKind.hero ? AppRadii.radiusLg : AppRadii.radiusMd,
          ),
          border: Border.all(color: c.outline),
        ),
        child: Padding(
          padding: EdgeInsets.all(
            kind == AppCardKind.standard
                ? AppSpacing.space3
                : AppSpacing.space4,
          ),
          child: child,
        ),
      ),
    );
    if (onTap == null) return card;
    return Pressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      heard: tapHeard,
      child: card,
    );
  }
}
