import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// A ring [filled] of the way round, clockwise from the top, with round
/// ends, in [ink] over the whole ring at [rest] of it: on a photo while it
/// uploads, and before "Photos" on the event's switch (V2PhotosUploading,
/// V2PhotosUploadingEvent; Motion 54, "The ring fills with the upload").
///
/// It moves to a new [filled] in `durationFast`, and with Reduce Motion on
/// too: "the ring still fills".
class PhotoRing extends StatelessWidget {
  const PhotoRing({
    super.key,
    required this.filled,
    required this.ink,
    required this.across,
    required this.stroke,
    required this.rest,
  });

  /// From 0 to 1.
  final double filled;
  final Color ink;

  /// The ring's size, edge to edge, and its line's.
  final double across;
  final double stroke;
  final double rest;

  @override
  Widget build(BuildContext context) => KeptTween<double>(
    tween: Tween(end: filled.clamp(0.0, 1.0)),
    duration: AppDurations.durationFast,
    curve: AppEasing.easeSettle,
    builder: (context, filled, _) => CustomPaint(
      size: Size.square(across),
      painter: _RingPainter(
        filled: filled,
        ink: ink,
        rest: rest,
        stroke: stroke,
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.filled,
    required this.ink,
    required this.rest,
    required this.stroke,
  });

  final double filled;
  final Color ink;
  final double rest;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final round = (Offset.zero & size).deflate(stroke / 2);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      round,
      0,
      math.pi * 2,
      false,
      line..color = ink.withValues(alpha: ink.a * rest),
    );
    if (filled <= 0) return;
    canvas.drawArc(
      round,
      -math.pi / 2,
      math.pi * 2 * filled,
      false,
      line..color = ink,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.filled != filled ||
      old.ink != ink ||
      old.rest != rest ||
      old.stroke != stroke;
}
