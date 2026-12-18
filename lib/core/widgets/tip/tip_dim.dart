import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';

/// The dim over the whole screen, `scrim` with no blur, with one clear
/// spot left in it (Tip README, Anatomy).
class TipDimPainter extends CustomPainter {
  const TipDimPainter({required this.spot, required this.scrim});

  final RRect spot;
  final Color scrim;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(spot);
    canvas.drawPath(path, Paint()..color = scrim);
  }

  @override
  bool shouldRepaint(TipDimPainter old) =>
      old.spot != spot || old.scrim != scrim;
}

/// The ring round the clear spot, as What's new's pictures draw it: 2
/// points of `coral` on a `coral-tint` halo 6 points out from the spot's
/// edge, the corners growing with them, as a CSS spread shadow does.
class TipRingPainter extends CustomPainter {
  const TipRingPainter({
    required this.spot,
    required this.coral,
    required this.coralTint,
  });

  final RRect spot;
  final Color coral;
  final Color coralTint;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawDRRect(
        spot.inflate(TourAmounts.ringHalo),
        spot,
        Paint()..color = coralTint,
      )
      ..drawDRRect(
        spot.inflate(TourAmounts.ringWidth),
        spot,
        Paint()..color = coral,
      );
  }

  @override
  bool shouldRepaint(TipRingPainter old) =>
      old.spot != spot || old.coral != coral || old.coralTint != coralTint;
}
