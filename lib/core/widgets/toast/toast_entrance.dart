import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'toast_message.dart';

/// A toast on its way in or out, as its [entrance] draws it. [place] runs
/// from 0, away, to 1, in place: forward over `durationBase`, back over
/// `durationFast`.
///
/// - Glide (Motion 12): it slides up from 1.4 times its own height below.
/// - Settle (Motion 23): it rises `space-4` over the whole of [place], and
///   fades in over the first `durationFast` of it.
///
/// Text never changes size; the toast moves whole. Reduce Motion is the
/// host's to handle: it fades instead of using this.
class ToastEntranceMotion extends StatelessWidget {
  const ToastEntranceMotion({
    super.key,
    required this.entrance,
    required this.place,
    required this.child,
  });

  final AppToastEntrance entrance;
  final Animation<double> place;
  final Widget child;

  /// The share of the rise the Settle fade takes: `durationFast` of
  /// `durationBase`.
  static final double _fadeShare =
      AppDurations.durationFast.inMicroseconds /
      AppDurations.durationBase.inMicroseconds;

  @override
  Widget build(BuildContext context) {
    return switch (entrance) {
      AppToastEntrance.glide => SlideTransition(
        position: place.drive(
          Tween(
            begin: const Offset(0, MotionAmounts.toastDrop),
            end: Offset.zero,
          ).chain(CurveTween(curve: AppEasing.easeGlide)),
        ),
        child: child,
      ),
      AppToastEntrance.settle => FadeTransition(
        opacity: place.drive(
          CurveTween(
            curve: Interval(0, _fadeShare, curve: AppEasing.easeSettle),
          ),
        ),
        child: _Rise(
          rise: place.drive(CurveTween(curve: AppEasing.easeSettle)),
          child: child,
        ),
      ),
    };
  }
}

/// Up `space-4` into place as [rise] goes from 0 to 1.
class _Rise extends AnimatedWidget {
  const _Rise({required Animation<double> rise, required this.child})
    : super(listenable: rise);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final done = (listenable as Animation<double>).value;
    return Transform.translate(
      offset: Offset(0, AppSpacing.space4 * (1 - done)),
      child: child,
    );
  }
}
