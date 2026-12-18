import 'package:material_ui/material_ui.dart';

import '../birthday_models.dart';

/// The birthday plan's Group card row (V2BdayPlan, V2BdayPlanAfter,
/// Builds 8 and 20): how many have signed and whether you have; after the
/// day, "Sent with 7 messages · Priya opened it". It opens signing
/// (`AppRoutes.birthdaySign`) while the card can still be signed.
///
/// A stub from Part G: Part B draws it. Until then it takes no room.
class GroupCardRow extends StatelessWidget {
  const GroupCardRow({super.key, required this.plan});

  final BirthdayPlan plan;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
