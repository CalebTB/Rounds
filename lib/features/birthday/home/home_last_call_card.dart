import 'package:material_ui/material_ui.dart';

import '../birthday_models.dart';

/// Home's card the day before, for someone who hasn't signed (V2BdayHomeLast,
/// Builds 7): "Priya's card goes out tomorrow", the signers' faces, Sign the
/// card and Open the birthday plan.
///
/// A stub from Part G: Part B draws it. Until then it takes no room.
class HomeLastCallCard extends StatelessWidget {
  const HomeLastCallCard({super.key, required this.birthday});

  final LastCall birthday;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
