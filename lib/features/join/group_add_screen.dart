import 'package:material_ui/material_ui.dart';

import 'join_or_start_screen.dart';

/// Start or join another group (Sprint 16), opened from the bottom of the
/// group selector. For now it is Join or start a group as it is; its own
/// task gives it a way back and lands you in the new group.
class GroupAddScreen extends StatelessWidget {
  const GroupAddScreen({super.key});

  @override
  Widget build(BuildContext context) => const JoinOrStartScreen();
}
