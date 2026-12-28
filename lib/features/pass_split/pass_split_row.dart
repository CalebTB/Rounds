import 'package:material_ui/material_ui.dart';

/// Split the cost, on the pass page (V2PlusPassSplit, V2PlusPassShares). It
/// takes no room until plus-3 Part B fills it.
class PassSplitRow extends StatelessWidget {
  const PassSplitRow({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
