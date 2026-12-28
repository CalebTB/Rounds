import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// The dots that burst out from the middle of the match card as your match
/// turns toward you (Motion 8 · Secret Santa reveal, "Dots burst out from
/// the card"): ten dots in the brand colours (coral as the accent that
/// reads on the card's `plum`), flying out to `MotionAmounts.matchBurst` as
/// they grow, in by `MotionAmounts.matchBurstShownAt` of the run and gone
/// by its end.
///
/// [run] goes from 0 to 1 over the burst; at either end nothing shows. It
/// paints over the card and past its edges, and takes no taps.
class MatchBurst extends StatelessWidget {
  const MatchBurst({super.key, required this.run});

  final double run;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: CustomPaint(
          painter: _BurstPainter(
            run: run,
            colors: [
              c.accentOnPrimary,
              c.sunny,
              c.mint,
              c.lavender,
              c.accentOnPrimary,
              c.sunny,
              c.mint,
              c.lavender,
              c.accentOnPrimary,
              c.mint,
            ],
          ),
        ),
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  _BurstPainter({required this.run, required this.colors});

  final double run;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (run <= 0 || run >= 1) return;
    const shownAt = MotionAmounts.matchBurstShownAt;
    final opacity = run < shownAt
        ? run / shownAt
        : 1 - (run - shownAt) / (1 - shownAt);
    final out = AppEasing.easeSettle.transform(run);
    final scale = lerpDouble(MotionAmounts.matchBurstFrom, 1, out)!;
    final middle = size.center(Offset.zero);
    const points = MotionAmounts.matchBurst;
    for (var i = 0; i < points.length; i++) {
      final to = Offset(
        points[i].dx * size.width / 2,
        points[i].dy * size.height / 2,
      );
      canvas.drawCircle(
        middle + to * out,
        MotionAmounts.matchBurstDot / 2 * scale,
        Paint()
          ..color = colors[i % colors.length].withValues(
            alpha: opacity.clamp(0.0, 1.0),
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) =>
      old.run != run || !listEquals(old.colors, colors);
}
