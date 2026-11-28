import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'new_group_progress.dart';

/// The group's card at the top of Home for a new group (MvpHomeNew,
/// MvpHomeNewJoined): "Your group", the name, and "Just you so far", or,
/// once friends are in, their avatars at `avatar-xs` with "3 friends
/// joined" beside them.
///
/// A screen reader hears the count once, from the avatars.
class HomeGroupCard extends StatelessWidget {
  const HomeGroupCard({super.key, required this.progress});

  final NewGroupProgress progress;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final friends = progress.friends;
    if (friends.isEmpty) {
      return GroupCard(
        name: progress.groupName,
        overline: strings.homeNewYourGroup,
        detail: strings.homeNewJustYou,
      );
    }
    final joined = strings.homeNewFriendsJoined(friends.length);
    return GroupCard(
      name: progress.groupName,
      overline: strings.homeNewYourGroup,
      detailLine: Row(
        spacing: AppSpacing.space2,
        children: [
          AppAvatarStack(
            size: AvatarSize.xs,
            semanticLabel: joined,
            people: [
              for (final friend in friends)
                (
                  name: friend.firstName,
                  color: AvatarColor.forJoinOrder(friend.joinOrder),
                  photo: null,
                ),
            ],
          ),
          Flexible(
            child: ExcludeSemantics(
              child: Text(
                joined,
                style: AppTextStyles.footnote.copyWith(
                  color: context.colors.textMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
