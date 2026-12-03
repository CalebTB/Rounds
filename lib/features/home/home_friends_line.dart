import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';

/// The group card's last line on Home once friends are in
/// (MvpHomeNewJoined): their avatars at `avatar-xs`, then "3 friends
/// joined" `space-2` after them in `footnote` and `text-muted`, centred on
/// them, as the board draws it. When a word of it would not fit beside the
/// avatars, at large text on a small phone, the words go under them
/// (`TextAndEnd`).
///
/// A screen reader hears the count once, from the avatars.
class HomeFriendsLine extends StatelessWidget {
  const HomeFriendsLine({super.key, required this.friends});

  /// Everyone in the group but you, in the order they joined.
  final List<CrewMember> friends;

  @override
  Widget build(BuildContext context) {
    final joined = AppLocalizations.of(
      context,
    ).homeNewFriendsJoined(friends.length);
    return TextAndEnd(
      endLeads: true,
      endMaxShare: null,
      beside: AppSpacing.space2,
      text: ExcludeSemantics(
        child: Text(
          joined,
          style: AppTextStyles.footnote.copyWith(
            color: context.colors.textMuted,
          ),
        ),
      ),
      end: AppAvatarStack(
        size: AvatarSize.xs,
        semanticLabel: joined,
        people: [
          for (final friend in friends)
            (
              name: friend.firstName,
              color: AvatarColor.forJoinOrder(friend.joinOrder),
              photo: null,
              id: friend.id,
            ),
        ],
      ),
    );
  }
}
