import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// The error state's picture: the two circles pulled apart, no overlap,
/// left `fill` and right `coral-tint` (ErrorState README and preview).
/// Decoration only; screen readers skip it.
class CirclesApart extends StatelessWidget {
  const CirclesApart({super.key, required this.height});

  /// The picture's height, from a size token. Its width follows the board's
  /// 150 by 100 box.
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: AspectRatio(
          aspectRatio: _ApartPainter.boxWidth / _ApartPainter.boxHeight,
          child: CustomPaint(painter: _ApartPainter(c.fill, c.coralTint)),
        ),
      ),
    );
  }
}

class _ApartPainter extends CustomPainter {
  _ApartPainter(this.left, this.right);

  final Color left;
  final Color right;

  // The ErrorState preview's geometry: in a 150 by 100 box, two circles of
  // radius 34 centred at (38, 50) and (112, 50).
  static const double boxWidth = 150;
  static const double boxHeight = 100;
  static const double _radius = 34;
  static const double _leftX = 38;
  static const double _rightX = 112;
  static const double _middle = 50;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / boxWidth, size.height / boxHeight)
      ..drawCircle(Offset(_leftX, _middle), _radius, Paint()..color = left)
      ..drawCircle(Offset(_rightX, _middle), _radius, Paint()..color = right)
      ..restore();
  }

  @override
  bool shouldRepaint(_ApartPainter old) =>
      old.left != left || old.right != right;
}
