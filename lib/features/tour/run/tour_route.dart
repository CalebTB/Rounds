import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/motion/keeps_motion_length.dart';

/// The route the tour plays in, on the root navigator so its dim covers
/// the tab bar too (tour-1, Builds 10). It draws nothing of its own and
/// comes and goes at once: the tour's own layer fades the dim in and out.
/// Android's back gesture is handed to [onBack], which ends the tour.
class TourRoute extends PopupRoute<void> with KeepsMotionLength<void> {
  TourRoute({required this.builder, required this.onBack, this.themes});

  final WidgetBuilder builder;
  final VoidCallback onBack;
  final CapturedThemes? themes;

  @override
  Color? get barrierColor => null;

  /// The tour's layer takes the taps itself.
  @override
  bool get barrierDismissible => false;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => Duration.zero;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final page = PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: Builder(builder: builder),
    );
    return themes?.wrap(page) ?? page;
  }
}
