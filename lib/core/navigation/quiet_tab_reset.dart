import 'package:flutter/widgets.dart';

/// The tab navigators whose pages are being dropped as their tab comes
/// back (Caleb, Sprint 11: a tab left on Your profile comes back on its
/// root screen). A page leaving one of them goes at once, with no slide,
/// so the tab only crossfades in, as any tab switch does (`PushPage`).
abstract final class QuietTabReset {
  static final _navigators = <NavigatorState>{};

  /// Pages leaving [navigator] go at once until [endAfterFrame].
  static void start(NavigatorState? navigator) {
    if (navigator != null) _navigators.add(navigator);
  }

  /// Whether a page leaving [navigator] goes at once.
  static bool isOn(NavigatorState? navigator) =>
      _navigators.contains(navigator);

  /// Ends every quiet reset after the frame being built, in which the
  /// tab's navigator drops its pages.
  static void endAfterFrame() {
    if (_navigators.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _navigators.clear());
  }
}
