import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'home_friends_line.dart';
import 'new_group_progress.dart';

/// The group's card at the top of Home for a new group (MvpHomeNew,
/// MvpHomeNewJoined): "Your group", the name, and "Just you so far", or,
/// once friends are in, their avatars with "3 friends joined"
/// (`HomeFriendsLine`).
class HomeGroupCard extends StatelessWidget {
  const HomeGroupCard({super.key, required this.progress});

  final NewGroupProgress progress;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final friends = progress.friends;
    return GroupCard(
      name: progress.groupName,
      overline: strings.homeNewYourGroup,
      detail: friends.isEmpty ? strings.homeNewJustYou : null,
      detailLine: friends.isEmpty ? null : HomeFriendsLine(friends: friends),
    );
  }
}
