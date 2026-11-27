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
  });

  final MarkColors colors;

  /// The square box, from a size token.
  final double size;

  /// 0 at rest, 1 at the widest point of the loader's breath.
  final double breath;

  /// 1 normally. With Reduce Motion on, the loader fades only the lens.
  final double lensOpacity;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _MarkPainter(colors, breath, lensOpacity)),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.colors, this.breath, this.lensOpacity);

  final MarkColors colors;
  final double breath;
  final double lensOpacity;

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
    final shift = MotionAmounts.loaderDrift * breath;
    canvas
      ..drawCircle(
        Offset(_leftX - shift, _middle),
        _radius,
        Paint()..color = colors.left,
      )
      ..drawCircle(
        Offset(_rightX + shift, _middle),
        _radius,
        Paint()..color = colors.right,
      )
      ..translate(_middle, _middle)
      ..scale(
        lerpDouble(1, MotionAmounts.loaderLensWide, breath)!,
        lerpDouble(1, MotionAmounts.loaderLensTall, breath)!,
      )
      ..translate(-_middle, -_middle)
      ..drawPath(
        _lens,
        Paint()
          ..color = colors.lens.withValues(alpha: colors.lens.a * lensOpacity),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.colors != colors ||
      old.breath != breath ||
      old.lensOpacity != lensOpacity;
}
