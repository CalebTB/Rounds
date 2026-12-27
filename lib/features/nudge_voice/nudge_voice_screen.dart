import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';

/// Nudge voice (V2NudgeVoice; plus-2 Part A2): how a group's nudges sound,
/// pushed over the Group settings that opened it
/// (`AppRoutes.nudgeVoiceOver`). Empty until Part A2: nothing in the app
/// opens it yet.
class NudgeVoiceScreen extends StatelessWidget {
  const NudgeVoiceScreen({super.key, this.groupId});

  /// The group Your groups opened, or null for the selected one, as in
  /// `ManageScreen`.
  final String? groupId;

  @override
  Widget build(BuildContext context) => ColoredBox(color: context.colors.bg);
}
