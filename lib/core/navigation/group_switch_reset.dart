import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../setup/setup_gate.dart';
import 'group_landing.dart';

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
class GroupSwitchReset extends ConsumerStatefulWidget {
  const GroupSwitchReset({
    super.key,
    required this.currentRoot,
    required this.tabRoots,
    required this.child,
  });

  /// The current tab's root path, where a switch lands by default.
  final String Function() currentRoot;

  /// Every tab's root path.
  final List<String> tabRoots;

  final Widget child;

  @override
  ConsumerState<GroupSwitchReset> createState() => _GroupSwitchResetState();
}

class _GroupSwitchResetState extends ConsumerState<GroupSwitchReset> {
  bool _resetting = false;

  void _switched(String? before, String? after) {
    if (before == null || after == null || before == after) return;
    final landing = ref.read(groupLandingProvider).take();
    final router = GoRouter.of(context);
    final root = landing == null ? widget.currentRoot() : _tabRootOf(landing);
    router.go(root ?? landing!);
    setState(() => _resetting = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _resetting = false);
      if (landing == null || root == null || landing == root) return;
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
    ref.listen<String?>(currentGroupIdProvider, _switched);
    return _resetting ? const SizedBox.shrink() : widget.child;
  }
}
