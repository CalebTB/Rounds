import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'group_landing.dart';
import 'long_away.dart';

/// Holds the tabs' navigators ([child], the router's shell) and, when
/// another group is selected (`SetupGate.groupSelected`, or the selected
/// one left), sends every tab back to its root for the new group, so
/// nothing of the old group stays on any tab's stack (Sprint 16).
///
/// The router keeps each tab's stack in the shell's own state, under a
/// global key, so the shell can't simply be keyed afresh. Instead the
/// current tab goes to its root, and the shell is left out for one frame:
/// its state and every tab's navigator are let go, and the shell comes
/// back with each tab on its root, where Motion 18's arrival plays.
///
/// A switch that lands somewhere (`GroupLanding`: Your groups, the bell, a
/// push) goes first to the root of the landing's tab, then, once the shell
/// is back, to the landing itself, so its page slides in as it would in
/// the same group rather than appearing.
///
/// Back after `AppConfig.homeAfter` or more away (`LongAway`), the same
/// reset lands on [homeRoot] in the same group, as a fresh start does,
/// after any open sheet on the root navigator has closed (Sprint 16.6).
class GroupSwitchReset extends ConsumerStatefulWidget {
  const GroupSwitchReset({
    super.key,
    required this.currentRoot,
    required this.tabRoots,
    required this.homeRoot,
    required this.selected,
    required this.child,
  });

  /// What is picked: the selected group (`currentGroupIdProvider`), or,
  /// for a one-off's tabs, the one-off (Sprint 17).
  final ProviderListenable<String?> selected;

  /// The current tab's root path, where a switch lands by default.
  final String Function() currentRoot;

  /// Every tab's root path.
  final List<String> tabRoots;

  /// Home's root path, where coming back after a long time away lands.
  final String homeRoot;

  final Widget child;

  @override
  ConsumerState<GroupSwitchReset> createState() => _GroupSwitchResetState();
}

class _GroupSwitchResetState extends ConsumerState<GroupSwitchReset> {
  bool _resetting = false;

  void _switched(String? before, String? after) {
    if (before == null || after == null || before == after) return;
    final landing = ref.read(groupLandingProvider).take();
    final root = landing == null ? widget.currentRoot() : _tabRootOf(landing);
    _reset(root ?? landing!, landing: landing);
  }

  /// Back after a long time away: sheets close, and every tab goes back
  /// to its root, on Home.
  void _longAway() {
    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((route) => route.settings is Page);
    _reset(widget.homeRoot);
  }

  /// Sends every tab back to its root, showing [root], then goes on to
  /// [landing] when it is somewhere under it.
  void _reset(String root, {String? landing}) {
    final router = GoRouter.of(context);
    router.go(root);
    setState(() => _resetting = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _resetting = false);
      if (landing == null || landing == root) return;
      // The shell is back on the tab's root: now the page slides in.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) router.go(landing);
      });
    });
  }

  /// The root of the tab [location] sits in, or null when it is in none.
  String? _tabRootOf(String location) {
    for (final root in widget.tabRoots) {
      if (location == root || location.startsWith('$root/')) return root;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(widget.selected, _switched);
    return LongAway(
      onLongAway: _longAway,
      child: _resetting ? const SizedBox.shrink() : widget.child,
    );
  }
}
