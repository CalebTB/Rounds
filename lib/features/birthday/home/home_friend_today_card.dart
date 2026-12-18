import 'package:material_ui/material_ui.dart';

import '../birthday_models.dart';

/// Home's card on a friend's birthday (V2BdayHomeToday, Builds 18): "Today",
/// "Priya's birthday", whether the card went out and was opened, Say happy
/// birthday and Open the birthday plan.
///
/// A stub from Part G: Part B draws it. Until then it takes no room.
class HomeFriendTodayCard extends StatelessWidget {
  const HomeFriendTodayCard({super.key, required this.birthday});

  final FriendToday birthday;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
