import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/keeps_motion_length.dart';
import '../motion/reduce_motion.dart';
import '../sheet/themed_scrim.dart';
import 'wheel_room.dart';

/// Opens an iPhone wheel from the bottom over the dimmed screen, for the
/// field [context] belongs to. Completes once it has closed.
///
/// It rises as a sheet does (Sheet README): on `easeSettle` in
/// `durationBase` while the scrim fades in, and leaves in `durationFast`.
/// With Reduce Motion on it doesn't move: it fades in and out over
/// `durationFast`.
///
/// Inside a `WheelRoom`, the form makes room for it and scrolls the field
/// up above it: [around], the fields the wheel fills together, when they
/// fit, or else the field itself.
Future<void> showWheel(
  BuildContext context, {
  required WidgetBuilder builder,
  BuildContext? around,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final room = WheelRoom.maybeOf(context)?..wheelOpened(context, around);
  try {
    await navigator.push(
      _WheelRoute<void>(
        builder: (context) =>
            WheelHeight(onHeight: room?.wheelHeight, child: builder(context)),
        reduceMotion: ReduceMotion.isOn(context),
        scrim: context.colors.scrim,
        barrierLabel: MaterialLocalizations.of(
          context,
        ).modalBarrierDismissLabel,
      ),
    );
  } finally {
    room?.wheelClosed();
  }
}

/// The wheel at the bottom of the screen, rising on the sheet's tokens, or
/// fading with Reduce Motion.
class _WheelRoute<T> extends PopupRoute<T>
    with KeepsMotionLength<T>, ThemedScrim<T> {
  _WheelRoute({
    required this.builder,
    required this.reduceMotion,
    required Color scrim,
    required this.barrierLabel,
  }) {
    startScrim(scrim);
  }

  final WidgetBuilder builder;
  final bool reduceMotion;

  @override
  final String barrierLabel;

  @override
  bool get barrierDismissible => true;

  @override
  Curve get barrierCurve =>
      reduceMotion ? MotionPlan.fade.curve : AppEasing.easeSettle;

  @override
  Duration get transitionDuration =>
      reduceMotion ? MotionPlan.fade.duration : AppDurations.durationBase;

  @override
  Duration get reverseTransitionDuration => AppDurations.durationFast;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => watchScrim(Builder(builder: builder));

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final Widget moving;
    if (reduceMotion) {
      moving = FadeTransition(
        opacity: animation.drive(CurveTween(curve: MotionPlan.fade.curve)),
        child: child,
      );
    } else {
      moving = SlideTransition(
        position: animation
            .drive(CurveTween(curve: AppEasing.easeSettle))
            .drive(Tween(begin: const Offset(0, 1), end: Offset.zero)),
        child: child,
      );
    }
    return Align(alignment: Alignment.bottomCenter, child: moving);
  }
}
