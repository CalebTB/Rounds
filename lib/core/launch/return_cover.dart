import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../theme/launch_amounts.dart';
import '../theme/theme.dart';
import '../widgets/brand/mark_colors.dart';
import 'gathering_mark.dart';

/// Where Motion 2's mark lands: how far its middle moves from the middle
/// of the screen, and how small it ends.
@immutable
class Landing {
  const Landing({required this.shift, required this.scale});

  /// From the middle of the cover to the middle of Home's top bar mark.
  final Offset shift;

  /// The top bar mark's size over the launch mark's.
  final double scale;

  /// The landing on [mark], a rect in a cover of [size].
  factory Landing.on(Rect mark, Size size) => Landing(
    shift: mark.center - size.center(Offset.zero),
    scale: mark.width / LaunchAmounts.returnMark,
  );
}

/// What the launch cover draws on one frame of Motion 2 · Launch → Home:
/// the plum ground and the mark in the middle of it.
///
/// [plum] is the ground's opacity, 1 until it fades out over Home. The
/// mark gathers ([circles], [lens]), breathes as the loader ([breath])
/// and, with a [landing], flies onto the top bar's mark as [flight] goes
/// 0 to 1, taking Home's colours ([home]) on the way. [markOpacity]
/// fades it instead, for the crossfade.
///
/// The cover keeps the light theme in both (`KeepLight`), so its plum and
/// on-plum are the light ones; [home] is the mark on Home's `bg` in the
/// app's own theme, so the mark lands in dark's colours on a dark Home.
class ReturnCover extends StatelessWidget {
  const ReturnCover({
    super.key,
    required this.plum,
    required this.markOpacity,
    required this.circles,
    required this.lens,
    required this.breath,
    required this.flight,
    required this.home,
    this.landing,
  });

  final double plum;
  final double markOpacity;
  final double circles;
  final double lens;
  final double breath;
  final double flight;
  final MarkColors home;
  final Landing? landing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final landing = this.landing;
    final t = landing == null ? 0.0 : flight;
    final from = MarkColors.onPlum(c);
    final to = home;
    Widget mark = GatheringMark(
      colors: MarkColors(
        left: Color.lerp(from.left, to.left, t)!,
        right: Color.lerp(from.right, to.right, t)!,
        lens: Color.lerp(from.lens, to.lens, t)!,
      ),
      size: LaunchAmounts.returnMark,
      circles: circles,
      lens: lens,
      breath: breath * (1 - t),
    );
    if (landing != null) {
      mark = Transform.translate(
        offset: landing.shift * t,
        child: Transform.scale(
          scale: lerpDouble(1, landing.scale, t),
          child: mark,
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Opacity(
          opacity: plum.clamp(0.0, 1.0),
          child: ColoredBox(color: c.plum),
        ),
        Center(
          child: Opacity(opacity: markOpacity.clamp(0.0, 1.0), child: mark),
        ),
      ],
    );
  }
}
