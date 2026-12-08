import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/group_mark.dart';
import '../groups/group_tint.dart';
import 'home_friends_line.dart';
import 'new_group_progress.dart';

/// The group's card at the top of Home for a new group (MvpHomeNew,
/// MvpHomeNewJoined): the group's photo once it has one, otherwise the
/// letter tile (`GroupMark`), "Your group", the name, and "Just you so
/// far", or, once friends are in, their avatars with "3 friends joined"
/// (`HomeFriendsLine`).
class HomeGroupCard extends ConsumerWidget {
  const HomeGroupCard({super.key, required this.progress});

  final NewGroupProgress progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final friends = progress.friends;
    final photo = progress.photoPath;
    final groupId = ref.watch(currentGroupIdProvider);
    final tint = groupTintOf(ref, groupId);
    return GroupCard(
      name: progress.groupName,
      // The letter tile until there is a photo, in the group's own tint.
      mark: photo == null
          ? GroupLetterTile(name: progress.groupName, tint: tint)
          : GroupMark(
              name: progress.groupName,
              photoPath: photo,
              groupId: groupId,
            ),
      overline: strings.homeNewYourGroup,
      detail: friends.isEmpty ? strings.homeNewJustYou : null,
      detailLine: friends.isEmpty ? null : HomeFriendsLine(friends: friends),
    );
  }
}
