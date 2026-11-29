import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'crew_group.dart';
import 'crew_invite_button.dart';
import 'crew_member_row.dart';
import 'crew_roster.dart';

/// The Crew tab once the group has loaded (MvpCrew, MvpCrewSolo): the
/// group card with Invite, then "Members" and everyone in it, you first.
/// When it's just you, the empty state fills the rest with Invite friends.
///
/// It scrolls under the pinned title; the screen's `LoadView` lets it be
/// pulled down to refresh (Motion 13). The Birthdays strip waits (Sprint
/// 1's "Not yet").
class CrewList extends StatelessWidget {
  const CrewList({
    super.key,
    required this.group,
    required this.personId,
    required this.onInvite,
    this.controller,
  });

  final CrewGroup group;

  /// Who is signed in: their row comes first, as "You".
  final String? personId;

  /// Opens Invite to group.
  final VoidCallback onInvite;

  /// The tab's scroll position, so tapping Crew again goes to the top.
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final roster = crewRoster(group, personId);
    final justYou = group.members.length <= 1;
    return CustomScrollView(
      controller: controller,
      slivers: [
        SliverToBoxAdapter(
          child: ContentMargins(
            child: Padding(
              padding: EdgeInsets.only(
                top: AppSpacing.space3,
                bottom: justYou ? 0 : AppSpacing.space6,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GroupCard(
                    name: group.name,
                    detail: strings.crewMemberCount(group.members.length),
                    action: CrewInviteButton(onPressed: onInvite),
                  ),
                  AppSectionHeading(strings.crewMembersHeading),
                  AppListGroup(
                    children: [
                      for (final member in roster)
                        CrewMemberRow(
                          member: member,
                          isYou: member.id == personId,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (justYou)
          SliverFillRemaining(
            hasScrollBody: false,
            child: ContentMargins(
              child: EmptyState(
                padding: EmptyState.underContent,
                title: strings.crewSoloTitle,
                message: strings.crewSoloMessage,
                actionLabel: strings.crewSoloAction,
                actionIcon: AppIcons.plus,
                onAction: onInvite,
              ),
            ),
          ),
      ],
    );
  }
}
