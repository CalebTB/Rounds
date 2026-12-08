import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'crew_birthdays.dart';
import 'crew_group.dart';
import 'crew_invite_button.dart';
import 'crew_member_row.dart';
import 'crew_roster.dart';
import 'group_mark.dart';

/// The Crew tab once the group has loaded (MvpCrew, MvpCrewSolo): the
/// group card, led by the group's photo or letter tile (`GroupMark`), with
/// Invite; then "Birthdays", the next three (`CrewBirthdays`); then
/// "Members" and everyone in it, you first, the owner tagged. A friend's
/// card or row opens their profile; your own row opens Your profile.
/// When it's just you, there are no birthdays to count down to but your
/// own: the strip is left out, as MvpCrewSolo draws it, and the empty
/// state fills the rest with Invite friends.
///
/// It scrolls under the pinned title; the screen's `LoadView` lets it be
/// pulled down to refresh (Motion 13).
class CrewList extends StatelessWidget {
  const CrewList({
    super.key,
    required this.group,
    required this.personId,
    required this.today,
    required this.onInvite,
    required this.onOpenMember,
    required this.onOpenYou,
    this.controller,
  });

  final CrewGroup group;

  /// Who is signed in: their row comes first, as "You".
  final String? personId;

  /// Today on this phone's calendar, for the birthdays' countdowns.
  final CalendarDay today;

  /// Opens Invite to group.
  final VoidCallback onInvite;

  /// Opens a friend's profile, by their id.
  final ValueChanged<String> onOpenMember;

  /// Opens Your profile, from your own row (Sprint 11).
  final VoidCallback onOpenYou;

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
                    mark: GroupMark(
                      name: group.name,
                      photoPath: group.photoPath,
                      groupId: group.id,
                    ),
                  ),
                  if (!justYou)
                    CrewBirthdays(
                      group: group,
                      personId: personId,
                      today: today,
                      onOpenMember: onOpenMember,
                    ),
                  AppSectionHeading(strings.crewMembersHeading),
                  AppListGroup(
                    children: [
                      for (final member in roster)
                        CrewMemberRow(
                          member: member,
                          isYou: member.id == personId,
                          onOpen: member.id == personId
                              ? onOpenYou
                              : () => onOpenMember(member.id),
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
