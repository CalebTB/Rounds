import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/reduce_motion.dart';

/// Where the reader is in a deck of windows: the current window a `plum`
/// pill `space-6` wide, the others `text-subtle` dots (V2WhatsNewCard).
/// Moving on stretches the new dot into the pill in `duration-fast` on
/// `ease-settle` (Motion 46); with Reduce Motion it changes in place.
///
/// A screen reader hears [label] ("Card 2 of 5"). A drawing, so it keeps
/// its size at every text size. A deck of one window has no dots.
class WindowDots extends StatelessWidget {
  const WindowDots({
    super.key,
    required this.index,
    required this.count,
    required this.label,
  }) : assert(index >= 0 && index < count);

  /// The current window, from 0.
  final int index;
  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final moves = !ReduceMotion.isOn(context);
    return Semantics(
      container: true,
      label: label,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: WhatsNewAmounts.dotGap,
          children: [
            for (var i = 0; i < count; i++)
              AnimatedContainer(
                duration: moves ? AppDurations.durationFast : Duration.zero,
                curve: AppEasing.easeSettle,
                width: i == index
                    ? WhatsNewAmounts.dotCurrentWidth
                    : WhatsNewAmounts.dot,
                height: WhatsNewAmounts.dot,
                decoration: BoxDecoration(
                  color: i == index ? c.plum : c.textSubtle,
                  borderRadius: BorderRadius.circular(AppRadii.radiusPill),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
