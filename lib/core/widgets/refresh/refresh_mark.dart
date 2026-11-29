import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../brand/circles_mark.dart';
import '../brand/mark_colors.dart';
import '../states/circles_loader.dart';

/// The mark at the top of a list being refreshed (Motion 13 · Pull to
/// refresh): while the list drops, the two circles come in from apart and
/// half size, together into the logo, and the lens pops in at the end;
/// then the mark breathes as the circles loader until the refresh lands.
///
/// [gather] runs from 0 to 1 with the drop. With [breathing] the loader
/// shows; without, the circles gather by [gather]. [still] is Reduce
/// Motion: nothing moves or scales, and the loader only fades in.
///
/// A screen reader hears "Refreshing" once, as the board labels the mark,
/// through both the gathering and the breathing.
class RefreshMark extends StatelessWidget {
  const RefreshMark({
    super.key,
    required this.gather,
    required this.breathing,
    required this.still,
  });

  final Animation<double> gather;
  final bool breathing;
  final bool still;

  static const _size = LoaderSize.refresh;

  static final Animatable<double> _together = CurveTween(
    curve: AppEasing.easeGlide,
  );

  static final Animatable<double> _lens = CurveTween(
    curve: const Interval(
      MotionAmounts.refreshLensFrom,
      1,
      curve: AppEasing.easePop,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).refreshingLabel,
      liveRegion: true,
      child: ExcludeSemantics(child: _mark(context)),
    );
  }

  Widget _mark(BuildContext context) {
    final c = context.colors;
    final colors = MarkColors.on(c, c.bg);
    if (breathing || still) {
      return FadeTransition(
        opacity: gather,
        child: CirclesLoader(colors: colors, size: _size, announce: false),
      );
    }
    return AnimatedBuilder(
      animation: gather,
      builder: (context, _) {
        final t = _together.evaluate(gather);
        return Opacity(
          opacity: t,
          child: CirclesMark(
            colors: colors,
            size: _size.box,
            spread: MotionAmounts.refreshGatherApart * (1 - t),
            circleScale: lerpDouble(MotionAmounts.refreshGatherScale, 1, t)!,
            lensScale: _lens.evaluate(gather),
          ),
        );
      },
    );
  }
}
