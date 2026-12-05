import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActionSheet, CupertinoActionSheetAction;
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/keeps_motion_length.dart';
import '../motion/reduce_motion.dart';
import 'themed_scrim.dart';

/// One choice in an iPhone action sheet: its [label] and what picking it
/// returns.
typedef PhoneSheetChoice<T> = ({String label, T value});

/// Opens iPhone's own action sheet (`CupertinoActionSheet`) from the
/// bottom over the dimmed screen: an optional [title], the [choices], and
/// [cancelLabel] apart under them, as iPhone draws its choosers where it
/// has none of its own, such as the maps apps for an address (Sprint 5,
/// decision 7). Returns the picked choice's value, or null for Cancel or a
/// tap outside.
///
/// It rises as the app's own sheets and the date wheels do (Sheet README):
/// on `easeSettle` in `durationBase` while the scrim fades in, and leaves
/// in `durationFast`. With Reduce Motion on it doesn't move: it fades in
/// and out over `durationFast`. Its look is iPhone's.
Future<T?> showPhoneActionSheet<T>(
  BuildContext context, {
  String? title,
  required List<PhoneSheetChoice<T>> choices,
  required String cancelLabel,
}) => Navigator.of(context, rootNavigator: true).push(
  _ActionSheetRoute<T>(
    reduceMotion: ReduceMotion.isOn(context),
    scrim: context.colors.scrim,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    builder: (sheet) => CupertinoActionSheet(
      title: title == null ? null : Text(title),
      actions: [
        for (final choice in choices)
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(sheet).pop(choice.value),
            child: Text(choice.label),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        isDefaultAction: true,
        onPressed: () => Navigator.of(sheet).pop(),
        child: Text(cancelLabel),
      ),
    ),
  ),
);

/// The sheet at the bottom of the screen, rising on the sheet's tokens, or
/// fading with Reduce Motion.
class _ActionSheetRoute<T> extends PopupRoute<T>
    with KeepsMotionLength<T>, ThemedScrim<T> {
  _ActionSheetRoute({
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
