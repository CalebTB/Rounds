import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// A route's scrim that follows the theme while the route is open
/// (Sprint 14): switching the phone between light and dark under an open
/// sheet, wheel or form changes the dimmed screen with everything else,
/// with nothing left in the old theme's scrim.
///
/// The route starts with the scrim of the screen that opened it, and puts
/// [watchScrim] around its page, which reads the theme's scrim each time
/// the theme changes and redraws the barrier when it differs.
mixin ThemedScrim<T> on ModalRoute<T> {
  Color? _scrim;

  /// The scrim the route opens with, from the screen that opened it.
  void startScrim(Color scrim) => _scrim = scrim;

  @override
  Color? get barrierColor => _scrim;

  /// [page], watching the theme's scrim.
  Widget watchScrim(Widget page) =>
      _ScrimWatch(onScrim: _followScrim, child: page);

  void _followScrim(Color scrim) {
    if (scrim == _scrim) return;
    _scrim = scrim;
    // The barrier is its own overlay entry: redraw it after this frame,
    // not while the page is building.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (isActive) changedInternalState();
    });
  }
}

class _ScrimWatch extends StatelessWidget {
  const _ScrimWatch({required this.onScrim, required this.child});

  final ValueChanged<Color> onScrim;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    onScrim(context.colors.scrim);
    return child;
  }
}
