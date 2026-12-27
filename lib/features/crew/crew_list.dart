import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../circles/circle.dart';
import '../circles/crew_circles.dart';
import '../photos/album/album_crew_card.dart';
import '../tour/tour_anchor.dart';
import 'crew_birthdays.dart';
import 'crew_chat_card.dart';
import 'crew_group.dart';
import 'crew_invite_button.dart';
import 'crew_member_row.dart';
import 'crew_roster.dart';
import 'group_mark.dart';

/// The Crew tab once the group has loaded (MvpCrew, MvpCrewSolo): the
/// group card, led by the group's photo or letter tile (`GroupMark`), with
/// Invite; then the crew chat's card (`CrewChatCard`, V2CrewChatCard,
/// Chat piece 2); then the album's card once the album has a photo
/// (`AlbumCrewCard`, V2AlbumCrew, photos-1); then "Birthdays", the next
/// three (`CrewBirthdays`); then
/// "Circles", the circles you're in and New circle (`CrewCircles`,
/// V2CircleCrew, Sprint 16.5); then
/// "Members" and everyone in it, you first, the owner tagged. A friend's
/// card or row opens their profile; your own row opens Your profile.
/// When it's just you, there are no birthdays to count down to but your
/// own: the crew chat, the strip and the circles, which need someone else,
/// are left out,
/// as MvpCrewSolo draws it, and the empty
/// state fills the rest with Invite friends.
///
/// It scrolls under the pinned title; the screen's `LoadView` lets it be
/// pulled down to refresh (Motion 13).
class CrewList extends StatelessWidget {
  const CrewList({
    super.key,
    required this.group,
    required this.circles,
    required this.personId,
    required this.today,
    required this.onInvite,
    required this.onOpenMember,
    required this.onOpenYou,
    required this.onOpenCircle,
    required this.onNewCircle,
    this.controller,
  });

  final CrewGroup group;

  /// The circles you're in, oldest first.
  final List<Circle> circles;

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

  /// Opens a circle, by its id (Sprint 16.5).
  final ValueChanged<String> onOpenCircle;

  /// Opens New circle.
  final VoidCallback onNewCircle;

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
                  if (!justYou) CrewChatCard(group: group),
                  AlbumCrewCard(groupId: group.id),
                  if (!justYou)
                    CrewBirthdays(
                      group: group,
                      personId: personId,
                      today: today,
                      onOpenMember: onOpenMember,
                    ),
                  if (!justYou)
                    TourAnchor(
                      id: TourAnchorId.crewCircles,
                      child: CrewCircles(
                        circles: circles,
                        onOpen: onOpenCircle,
                        onNew: onNewCircle,
                      ),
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
