import 'package:material_ui/material_ui.dart';

import 'join_or_start_screen.dart';

/// Start or join another group (V2GroupAdd, Sprint 16), risen over the
/// tabs from the bottom of the group selector: Join or start a group with
/// Cancel and its own heading. Cancel goes back to the group you were in;
/// a start or join that works lands on the new group's Home, keeping the
/// others.
class GroupAddScreen extends StatelessWidget {
  const GroupAddScreen({super.key});

  @override
  Widget build(BuildContext context) => const JoinOrStartScreen.another();
}
