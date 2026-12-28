import 'package:material_ui/material_ui.dart';

/// Change the split and Undo the split, on an opened pass's cost (V2PlusCost).
/// It takes no room until plus-3 Part B fills it.
class PassCostMenu extends StatelessWidget {
  const PassCostMenu({super.key, required this.expenseId});

  final String expenseId;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
