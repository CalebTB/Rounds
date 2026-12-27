import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/keeps_motion_length.dart';
import '../motion/reduce_motion.dart';
import 'app_sheet_panel.dart';
import 'themed_scrim.dart';

/// Shows a Rounds sheet over a dimmed screen and returns what it pops
/// with (Sheet README).
///
/// It rises on `easeGlide` in `durationBase` while the scrim fades in, and
/// leaves the same way (Motion 10). Three ways out, always: the close
/// button, the scrim, a downward drag; on Android the back gesture too.
/// With Reduce Motion on it crossfades in `durationFast`.
///
/// Not for choosing a photo or a file: those open the phone's own sheets.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  bool onBg = false,
  bool pinnedHeader = false,
  required WidgetBuilder builder,
}) {
  // The root navigator, so the sheet and its scrim cover the tab bar too.
  final navigator = Navigator.of(context, rootNavigator: true);
  return navigator.push(
    AppSheetRoute<T>(
      title: title,
      subtitle: subtitle,
      onBg: onBg,
      pinnedHeader: pinnedHeader,
      builder: builder,
      reduceMotion: ReduceMotion.isOn(context),
      scrim: context.colors.scrim,
      dismissLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
    ),
  );
}

/// The route behind [showAppSheet].
class AppSheetRoute<T> extends PopupRoute<T>
    with KeepsMotionLength<T>, ThemedScrim<T> {
  AppSheetRoute({
    required this.title,
    required this.subtitle,
    this.onBg = false,
    this.pinnedHeader = false,
    required this.builder,
    required this.reduceMotion,
    required Color scrim,
    required this.dismissLabel,
    this.themes,
  }) {
    startScrim(scrim);
  }

  final String title;
  final String? subtitle;

  /// Whether the panel is on `bg` (AppSheetPanel.onBg).
  final bool onBg;

  /// Whether the header stays put over content that scrolls itself
  /// (AppSheetPanel.pinnedHeader).
  final bool pinnedHeader;
  final WidgetBuilder builder;
  final bool reduceMotion;
  final String dismissLabel;
  final CapturedThemes? themes;

  /// True while a finger moves the sheet, so it follows the finger.
  final ValueNotifier<bool> _dragging = ValueNotifier(false);

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => dismissLabel;

  @override
  Curve get barrierCurve =>
      reduceMotion ? MotionPlan.fade.curve : AppEasing.easeGlide;

  @override
  Duration get transitionDuration =>
      reduceMotion ? MotionPlan.fade.duration : AppDurations.durationBase;

  /// Motion 10 draws the sheet leaving at 350 ms; the nearest token is
  /// `durationBase`.
  @override
  Duration get reverseTransitionDuration => transitionDuration;

  /// False while the sheet's body refuses to close (a `PopScope` that
  /// can't pop, as a working ask-first sheet's): a drag can't take it away.
  bool get _canDragAway =>
      isCurrent && popDisposition != RoutePopDisposition.doNotPop;

  void _dragUpdate(double delta, double panelHeight) {
    if (!_canDragAway || panelHeight <= 0) return;
    _dragging.value = true;
    controller!.value -= delta / panelHeight;
  }

  void _dragEnd(double velocity) {
    if (!_canDragAway) return;
    final closes =
        velocity > GestureAmounts.sheetFlingSpeed ||
        (velocity > -GestureAmounts.sheetFlingSpeed &&
            controller!.value < GestureAmounts.sheetCloseBelow);
    if (closes) {
      navigator!.pop();
    } else {
      controller!.forward().whenCompleteOrCancel(() => _dragging.value = false);
    }
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final panel = AppSheetPanel(
      title: title,
      subtitle: subtitle,
      onBg: onBg,
      pinnedHeader: pinnedHeader,
      onClose: () => Navigator.of(context).maybePop(),
      onDragUpdate: _dragUpdate,
      onDragEnd: _dragEnd,
      child: Builder(builder: builder),
    );
    final Widget moving;
    if (reduceMotion) {
      moving = FadeTransition(
        opacity: animation.drive(CurveTween(curve: MotionPlan.fade.curve)),
        child: panel,
      );
    } else {
      moving = ValueListenableBuilder<bool>(
        valueListenable: _dragging,
        child: panel,
        builder: (context, dragging, child) => SlideTransition(
          position:
              (dragging
                      ? animation
                      : animation.drive(CurveTween(curve: AppEasing.easeGlide)))
                  .drive(Tween(begin: const Offset(0, 1), end: Offset.zero)),
          child: child,
        ),
      );
    }
    final page = MediaQuery.removePadding(
      context: context,
      removeTop: true,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: LayoutBuilder(
            builder: (context, constraints) => ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: AppSizes.contentMax,
                maxHeight:
                    constraints.maxHeight * ComponentAmounts.sheetMaxShare,
              ),
              child: moving,
            ),
          ),
        ),
      ),
    );
    // Inside the opener's own themes, so a sheet over a screen that keeps
    // its own theme, as the open photo keeps dark, dims with that theme's
    // scrim and not the phone's.
    final watched = watchScrim(page);
    return themes?.wrap(watched) ?? watched;
  }

  @override
  void dispose() {
    _dragging.dispose();
    super.dispose();
  }
}
