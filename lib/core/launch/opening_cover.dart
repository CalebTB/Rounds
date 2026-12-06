import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../theme/launch_amounts.dart';
import '../theme/theme.dart';

/// The plum over the whole screen with the logo in the middle, as the
/// launch draws it (Motions 25 and 26; Dec 5), and the overlap opening
/// into the screen under it: a circle cut out of the plum, growing from
/// the lens until the screen shows whole.
///
/// [open] is the opening, on its curve: 0 closed, 1 open. [markOpacity]
/// fades the logo. [plum] is the whole cover's opacity, for the fast
/// crossfade. It sits in the light theme (`KeepLight`), so the plum is the
/// light one in both themes.
class OpeningCover extends StatelessWidget {
  const OpeningCover({
    super.key,
    required this.mark,
    this.open = 0,
    this.markOpacity = 1,
    this.plum = 1,
    this.openFrom = LaunchAmounts.openingFromPerAvatar,
  });

  final Widget mark;
  final double open;
  final double markOpacity;
  final double plum;

  /// The opening's first radius, in `avatar-lg`s: Motion 26's, unless
  /// told (Motion 25 starts at `startUpOpeningFromPerAvatar`).
  final double openFrom;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Opacity(
      opacity: plum.clamp(0.0, 1.0),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _PlumWithOpening(c.plum, open, openFrom)),
          Center(
            child: Opacity(opacity: markOpacity.clamp(0.0, 1.0), child: mark),
          ),
        ],
      ),
    );
  }

  /// The logo's box on the cover (the boards' `calc(var(--avatar-lg) *
  /// 2)`).
  static const double markSize =
      AppSizes.avatarLg * LaunchAmounts.coverMarkPerAvatar;
}

class _PlumWithOpening extends CustomPainter {
  _PlumWithOpening(this.plum, this.open, this.openFrom);

  final Color plum;
  final double open;
  final double openFrom;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = plum;
    final whole = Offset.zero & size;
    if (open <= 0) {
      canvas.drawRect(whole, paint);
      return;
    }
    final middle = size.center(Offset.zero);
    // From the lens to past the farthest corner, so the screen shows
    // whole once it is open.
    final from = AppSizes.avatarLg * openFrom;
    final to = math.sqrt(middle.dx * middle.dx + middle.dy * middle.dy);
    final radius = lerpDouble(from, to, open)!;
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(whole)
        ..addOval(Rect.fromCircle(center: middle, radius: radius)),
      paint,
    );
  }

  @override
  bool shouldRepaint(_PlumWithOpening old) =>
      old.plum != plum || old.open != open || old.openFrom != openFrom;
}
