import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/keeps_motion_length.dart';
import '../motion/reduce_motion.dart';
import 'window_backdrop.dart';

/// Shows a window over the blurred app and returns what it pops with
/// (Window README), once it has gone and the screen under it can be heard
/// again. [builder] gives what floats over the blur, usually a
/// `WindowFrame`.
///
/// The app blurs and frosts over in `duration-base` on `ease-settle` as the
/// window rises, and clears in `duration-fast` as it leaves. With Reduce
/// Motion on the blur and the window fade in and out in `duration-fast`.
/// A tap on the blur closes it, and on Android the back gesture too.
///
/// With [rise] false it is there at once, blur and all, with nothing
/// coming in: for a window that is already up as the screen under it
/// opens, as What's new is when the launch opens onto Home. It still
/// leaves as above.
///
/// A screen reader hears it as a dialog named [label].
Future<T?> showAppWindow<T>({
  required BuildContext context,
  required String label,
  required WidgetBuilder builder,
  bool rise = true,
}) async {
  // The root navigator, so the blur covers the tab bar too.
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = AppWindowRoute<T>(
    label: label,
    builder: builder,
    reduceMotion: ReduceMotion.isOn(context),
    rise: rise,
    themes: InheritedTheme.capture(from: context, to: navigator.context),
  );
  final result = await navigator.push(route);
  await route.completed;
  return result;
}

/// The route behind [showAppWindow].
class AppWindowRoute<T> extends PopupRoute<T> with KeepsMotionLength<T> {
  AppWindowRoute({
    required this.label,
    required this.builder,
    required this.reduceMotion,
    this.rise = true,
    this.themes,
  });

  final String label;
  final WidgetBuilder builder;
  final bool reduceMotion;

  /// False when the window is there at once, with nothing coming in.
  final bool rise;
  final CapturedThemes? themes;

  @override
  Color? get barrierColor => null;

  /// The blur takes the taps that close it ([WindowBackdrop]).
  @override
  bool get barrierDismissible => false;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => !rise
      ? Duration.zero
      : reduceMotion
      ? MotionPlan.fade.duration
      : AppDurations.durationBase;

  @override
  Duration get reverseTransitionDuration => AppDurations.durationFast;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final page = Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: label,
      child: Stack(
        fit: StackFit.expand,
        children: [
          WindowBackdrop(
            shown: WindowShown(animation),
            onTap: () {
              if (isCurrent) navigator?.maybePop();
            },
          ),
          Builder(builder: builder),
        ],
      ),
    );
    return themes?.wrap(page) ?? page;
  }
}

/// How far a window is shown, from a route's [parent] run: eased on
/// `ease-settle` both ways, so it arrives and leaves quickly and slows to
/// rest (Motion 46).
class WindowShown extends Animation<double>
    with AnimationWithParentMixin<double> {
  WindowShown(this.parent);

  @override
  final Animation<double> parent;

  /// True while the window leaves.
  bool get closing => parent.status == AnimationStatus.reverse;

  @override
  double get value {
    final run = parent.value.clamp(0.0, 1.0);
    return closing
        ? 1 - AppEasing.easeSettle.transform(1 - run)
        : AppEasing.easeSettle.transform(run);
  }
}
