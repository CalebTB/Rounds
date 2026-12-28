import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// Buy Rounds+ for one group (V2PlusBuy; plus-1 Part B), rising over the
/// tabs (`AppRoutes.plusBuy`). Empty until Part B: nothing in the app opens
/// it yet.
class BuyScreen extends StatelessWidget {
  const BuyScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) => ColoredBox(color: context.colors.bg);
}
