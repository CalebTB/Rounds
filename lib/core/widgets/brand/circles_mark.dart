import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'mark_colors.dart';

/// The mark: two overlapping circles, the lens between them cut out in the
/// colour of the ground. Drawn from its geometry, not a file, so the loader
/// can breathe (design/system/assets/Logos/README.md).
class CirclesMark extends StatelessWidget {
  const CirclesMark({
    super.key,
    required this.colors,
    required this.size,
    this.breath = 0,
    this.lensOpacity = 1,
    this.spread = 0,
    this.circleScale = 1,
    this.lensScale = 1,
    this.turn = 0,
  });

  final MarkColors colors;

  /// The square box, from a size token.
  final double size;

  /// 0 at rest, 1 at the widest point of the loader's breath.
  final double breath;

  /// 1 normally. With Reduce Motion on, the loader fades only the lens.
  final double lensOpacity;

  /// How much further apart each circle sits, in the mark's 120-unit box:
  /// 0 at rest. Pull to refresh brings them together from apart.
  final double spread;

  /// Each circle's size, around its own centre: 1 at rest.
  final double circleScale;

  /// The lens's size, around the middle: 1 at rest, 0 before it pops in.
  final double lensScale;

  /// How far the two circles have turned around the middle, in turns: 0
  /// at rest. The launch spin (Motions 1, 25 and 26) turns them; the lens
  /// never turns.
  final double turn;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MarkPainter(
          colors,
          breath,
          lensOpacity,
          spread,
          circleScale,
          lensScale,
          turn,
        ),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(
    this.colors,
    this.breath,
    this.lensOpacity,
    this.spread,
    this.circleScale,
    this.lensScale,
    this.turn,
  );

  final MarkColors colors;
  final double breath;
  final double lensOpacity;
  final double spread;
  final double circleScale;
  final double lensScale;
  final double turn;

  // The Logos README geometry: in a 120 box, two circles of radius 34
  // centred at (46, 60) and (74, 60).
  static const double _box = 120;
  static const double _radius = 34;
  static const double _leftX = 46;
  static const double _rightX = 74;
  static const double _middle = 60;

  /// The lens: where the two circles overlap, between (60, 29.02) and
  /// (60, 90.98).
  static final Path _lens = () {
    final halfGap = (_rightX - _leftX) / 2;
    final halfHeight = math.sqrt(_radius * _radius - halfGap * halfGap);
    const radius = Radius.circular(_radius);
    return Path()
      ..moveTo(_middle, _middle - halfHeight)
      ..arcToPoint(Offset(_middle, _middle + halfHeight), radius: radius)
      ..arcToPoint(Offset(_middle, _middle - halfHeight), radius: radius)
      ..close();
  }();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / _box, size.height / _box);
    final shift = MotionAmounts.loaderDrift * breath + spread;
    canvas.save();
    if (turn != 0) {
      canvas
        ..translate(_middle, _middle)
        ..rotate(turn * 2 * math.pi)
        ..translate(-_middle, -_middle);
    }
    canvas
      ..drawCircle(
        Offset(_leftX - shift, _middle),
        _radius * circleScale,
        Paint()..color = colors.left,
      )
      ..drawCircle(
        Offset(_rightX + shift, _middle),
        _radius * circleScale,
        Paint()..color = colors.right,
      )
      ..restore();
    if (lensScale > 0) {
      canvas
        ..translate(_middle, _middle)
        ..scale(
          lerpDouble(1, MotionAmounts.loaderLensWide, breath)! * lensScale,
          lerpDouble(1, MotionAmounts.loaderLensTall, breath)! * lensScale,
        )
        ..translate(-_middle, -_middle)
        ..drawPath(
          _lens,
          Paint()
            ..color = colors.lens.withValues(
              alpha: colors.lens.a * lensOpacity,
            ),
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.colors != colors ||
      old.breath != breath ||
      old.lensOpacity != lensOpacity ||
      old.spread != spread ||
      old.circleScale != circleScale ||
      old.lensScale != lensScale ||
      old.turn != turn;
}
