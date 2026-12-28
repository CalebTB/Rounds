import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// A group's Rounds+ pass (V2PlusPass; plus-1 Part C), pushed over the
/// Group settings that opened it (`AppRoutes.passOver`). Empty until Part
/// C: nothing in the app opens it yet.
class PassScreen extends StatelessWidget {
  const PassScreen({super.key, this.groupId});

  /// The group Your groups opened, or null for the selected one, as in
  /// `ManageScreen`.
  final String? groupId;

  @override
  Widget build(BuildContext context) => ColoredBox(color: context.colors.bg);
}
