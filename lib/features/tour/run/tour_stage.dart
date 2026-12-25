import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/navigation/tab_switch.dart';
import '../../../core/theme/theme.dart';

/// The tabs the tour walks: which one is showing, and a way to switch to
/// another as a tap on the tab bar does (tour-1, Builds 10). Behind an
/// interface, so the tour's tests can give it tabs of their own.
abstract interface class TourStage {
  /// The path of the tab showing now (an `AppTab.path`), or null when
  /// that can't be told.
  String? get currentTab;

  /// Switches to the tab whose root is [path], landing on its root screen,
  /// and completes once its crossfade (Motion 9) has played.
  Future<void> openTab(String path);
}

/// The app's tabs, through the shell's own switch (`TabSwitch`), so the
/// tab bodies crossfade and the icon bounces exactly as a tap does.
class ShellTourStage implements TourStage {
  ShellTourStage._(this._router, this._tabs);

  /// The tabs [context] is inside. Read at once, so [context] has only to
  /// be mounted now: the Home screen, or the navigator of the tab Settings
  /// was opened in.
  factory ShellTourStage.of(BuildContext context) => ShellTourStage._(
    GoRouter.maybeOf(context),
    context.getInheritedWidgetOfExactType<TabSwitch>(),
  );

  final GoRouter? _router;
  final TabSwitch? _tabs;

  @override
  String? get currentTab {
    final router = _router;
    final tabs = _tabs;
    if (router == null || tabs == null) return null;
    final location = router.state.matchedLocation;
    for (final path in tabs.paths) {
      if (location == path || location.startsWith('$path/')) return path;
    }
    return null;
  }

  @override
  Future<void> openTab(String path) async {
    final tabs = _tabs;
    if (tabs == null || !tabs.paths.contains(path)) return;
    tabs.open(path, toRoot: true);
    await Future<void>.delayed(AppDurations.durationFast);
    await WidgetsBinding.instance.endOfFrame;
  }
}

/// Makes the stage for the tabs [context] is inside.
typedef TourStageOf = TourStage Function(BuildContext context);
