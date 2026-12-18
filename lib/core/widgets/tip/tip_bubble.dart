import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'tip_faces.dart';
import 'tip_fit.dart';
import 'tip_place.dart';
import 'tip_step.dart';
import 'tip_words.dart';

/// A tip's bubble (Tip README, Anatomy): `raised`, `radius-lg`, the 1px
/// `outline` edge and `shadow-float`, padded `space-4`, with a pointer on
/// the edge facing the control. It holds its words and buttons at rest,
/// or, when they don't fit the room it is given, fills that room with them
/// stacked (`TipFit`).
///
/// A screen reader hears "Tip 2 of 9", then the title and the line.
class TipBubble extends StatelessWidget {
  const TipBubble({
    super.key,
    required this.step,
    required this.side,
    required this.pointerLeft,
    required this.words,
    required this.onSkip,
    required this.onNext,
  });

  final TipStep step;
  final TipSide side;

  /// The pointer's left edge, from the bubble's left edge.
  final double pointerLeft;
  final TipWords words;
  final VoidCallback onSkip;

  /// Next, or Done on the last tip.
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final below = side == TipSide.below;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: step.label,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.raised,
              borderRadius: BorderRadius.circular(AppRadii.radiusLg),
              border: Border.all(color: c.outline),
              boxShadow: context.shadows.shadowFloat,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.space4),
              child: TipFit(
                compact: TipCompactFace(
                  step: step,
                  words: words,
                  onSkip: onSkip,
                  onNext: onNext,
                ),
                large: TipLargeFace(
                  step: step,
                  words: words,
                  onSkip: onSkip,
                  onNext: onNext,
                ),
              ),
            ),
          ),
          Positioned(
            left: pointerLeft,
            top: below ? -TourAmounts.pointerOut : null,
            bottom: below ? null : -TourAmounts.pointerOut,
            child: ExcludeSemantics(
              child: Transform.rotate(
                angle: math.pi / 4,
                child: SizedBox(
                  width: TourAmounts.pointerSize,
                  height: TourAmounts.pointerSize,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.raised,
                      borderRadius: BorderRadius.circular(
                        TourAmounts.pointerRadius,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
