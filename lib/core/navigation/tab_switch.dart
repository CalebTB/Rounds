import 'package:flutter/widgets.dart';

/// The tab shell's own way to switch tabs, for a screen inside the tabs
/// that sends you to another one, as Home's See all sends you to Events.
///
/// It runs the tab bar's path: the tab bodies crossfade (`TabCrossfade`)
/// and the tab's icon bounces (Motion 9), exactly as a tap on that tab
/// does. A plain `context.go` to a tab's path reaches the same place but
/// not through the bar's path, and leaves an event page a card opened
/// (Motion 14) on top of the tab, since that page isn't the router's.
///
/// The shell (`AppShell`) puts one over the tabs.
class TabSwitch extends InheritedWidget {
  const TabSwitch({
    super.key,
    required this.select,
    required this.paths,
    required super.child,
  });

  /// Switches to the tab at the index in [paths]. With `toRoot` the tab
  /// lands on its root screen, as tapping the tab you're on does, rather
  /// than where it was left.
  final void Function(int index, {bool toRoot}) select;

  /// The tabs' root paths, in order: a group's tabs, or a one-off's
  /// (Sprint 17).
  final List<String> paths;

  /// The shell's switch above [context].
  static TabSwitch of(BuildContext context) {
    final found = context.dependOnInheritedWidgetOfExactType<TabSwitch>();
    assert(found != null, 'TabSwitch.of is called inside the tabs only.');
    return found!;
  }

  /// Switches to the tab whose root is [path] (an `AppTab.path`).
  void open(String path, {bool toRoot = false}) {
    final index = paths.indexOf(path);
    assert(index >= 0, '$path is no tab.');
    select(index, toRoot: toRoot);
  }

  @override
  bool updateShouldNotify(TabSwitch oldWidget) =>
      select != oldWidget.select || paths != oldWidget.paths;
}
