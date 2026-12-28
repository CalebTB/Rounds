import 'package:material_ui/material_ui.dart';

/// The offer to split what Rounds+ cost, on the thank-you (V2PlusThanksSplit).
/// It takes no room until plus-3 Part B fills it.
class PassSplitOffer extends StatelessWidget {
  const PassSplitOffer({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
