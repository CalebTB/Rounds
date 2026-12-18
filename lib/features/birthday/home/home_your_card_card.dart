import 'package:material_ui/material_ui.dart';

import '../birthday_models.dart';

/// Home's card on your birthday, one per group (V2BdayHomeDay, Builds 16):
/// "Today · your birthday", "A card from The Usuals", the signers' faces, the
/// count and Open your card, which plays Motion 49 from the window.
///
/// A stub from Part G: Part E draws it. Until then it takes no room.
class HomeYourCardCard extends StatelessWidget {
  const HomeYourCardCard({super.key, required this.birthday});

  final YourCard birthday;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
