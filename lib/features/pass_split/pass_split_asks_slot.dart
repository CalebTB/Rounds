import 'package:material_ui/material_ui.dart';

/// Home's place for a renewal waiting to be split (V2PlusRenewAsk), beside
/// the split offers, for [groupId]. It takes no room until plus-3 Part B
/// fills it. With a card, [padding] is around it, as around the offers'.
class PassSplitAsksSlot extends StatelessWidget {
  const PassSplitAsksSlot({
    super.key,
    required this.groupId,
    this.padding = EdgeInsets.zero,
  });

  final String groupId;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
