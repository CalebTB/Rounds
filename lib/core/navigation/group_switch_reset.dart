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
/// current tab goes to its root, or where `GroupLanding` says, and the
/// shell is left out for one frame: its state and every tab's navigator
/// are let go, and the shell comes back with each tab on its root.
class GroupSwitchReset extends ConsumerStatefulWidget {
  const GroupSwitchReset({
    super.key,
    required this.currentRoot,
    required this.child,
  });

  /// The current tab's root path, where a switch lands by default.
  final String Function() currentRoot;

  final Widget child;

  @override
  ConsumerState<GroupSwitchReset> createState() => _GroupSwitchResetState();
}

class _GroupSwitchResetState extends ConsumerState<GroupSwitchReset> {
  bool _resetting = false;

  void _switched(String? before, String? after) {
    if (before == null || after == null || before == after) return;
    final landing = ref.read(groupLandingProvider).take();
    GoRouter.of(context).go(landing ?? widget.currentRoot());
    setState(() => _resetting = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _resetting = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(currentGroupIdProvider, _switched);
    return _resetting ? const SizedBox.shrink() : widget.child;
  }
}
