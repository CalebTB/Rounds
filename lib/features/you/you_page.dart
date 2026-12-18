import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../birthday/wishlist/yours/your_wishlist.dart';
import '../crew/crew_group.dart';
import '../crew/next_birthday.dart';
import '../member/member_birthday_card.dart';
import '../member/member_header.dart';
import '../money/pay_links.dart';
import '../your_groups/group_names.dart';
import 'you_avatar.dart';
import 'you_birthday_cards.dart';
import 'you_pay_links.dart';
import 'you_profile.dart';

/// Your profile in one scroll (MvpYou), laid out as a member's profile is:
/// your header, `space-3` under the top bar and `space-1` in from the
/// screen's margins, your photo or initial beside your name and your group;
/// your birthday card `space-4` under it; your Birthday cards, once you
/// have one (`YouBirthdayCards`, V2BdayYouCards); "How friends pay you"
/// (`YouPayLinks`); Your wishlist (`YourWishlist`, V2BdayWishMine), then
/// your group, Your groups, "Answered an invite on
/// the web?" (Sprint 18) and Settings in one list group, each `space-5`
/// under what is above it. In several groups, the
/// line under your name counts them ("In 3 groups", V2You): one profile
/// and one set of pay links cover them all.
class YouPage extends StatelessWidget {
  const YouPage({
    super.key,
    required this.profile,
    required this.me,
    required this.group,
    required this.links,
    required this.today,
    required this.onEdit,
    required this.onOpenGroup,
    required this.onOpenGroups,
    required this.onOpenSettings,
    required this.onWebAnswers,
    this.groupNames = const [],
    this.oneOff,
  });

  final YouProfile profile;

  /// You in your group: your role and your colour.
  final CrewMember me;

  /// Your selected group, or null with none: someone whose only places
  /// are one-offs (Sprint 17) has no group row.
  final CrewGroup? group;
  final PayLinks links;

  /// Today on this phone's calendar (`PhoneToday.day`).
  final CalendarDay today;
  final VoidCallback onEdit;

  /// The one-off you are in, with its Mute and Leave (Sprint 17), above
  /// your group's rows; null outside a one-off. A one-off has no Settings
  /// tab: they live here, as a group's do in Manage group (Caleb, Dec 12).
  final Widget? oneOff;

  final VoidCallback onOpenGroup;
  final VoidCallback onOpenGroups;
  final VoidCallback onOpenSettings;

  /// "Answered an invite on the web?" (Sprint 18): brings over answers
  /// kept on a guest page with another email than this account's.
  final VoidCallback onWebAnswers;

  /// The names of every group you are in, oldest joined first (Sprint 16).
  /// With more than one, the line under your name counts them.
  final List<String> groupNames;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final shown = CrewMember(
      id: me.id,
      firstName: profile.firstName,
      birthMonth: profile.birthMonth ?? 0,
      birthDay: profile.birthDay ?? 0,
      role: me.role,
      joinedAt: me.joinedAt,
      joinOrder: me.joinOrder,
    );
    final inGroup = group;
    final names = groupNamesLine(strings, groupNames);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  AppSpacing.space3,
                  AppSpacing.space1,
                  0,
                ),
                child: MemberHeader(
                  member: shown,
                  groupName: inGroup?.name,
                  line: groupNames.length > 1
                      ? strings.yourGroupsIn(groupNames.length)
                      : null,
                  avatar: YouAvatar(
                    personId: me.id,
                    name: profile.firstName,
                    color: AvatarColor.forPerson(me.id),
                  ),
                ),
              ),
              // A profile with no birthday yet (Sprint 18) has no card.
              if (profile case YouProfile(
                birthMonth: final month?,
                birthDay: final day?,
              ))
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space4),
                  child: MemberBirthdayCard(
                    next: NextBirthday.of(month: month, day: day, today: today),
                    today: today,
                  ),
                ),
              // Your Birthday cards (bday-1, Builds 19), only once you
              // have one.
              const YouBirthdayCards(
                padding: EdgeInsets.only(top: AppSpacing.space5),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space5),
                child: YouPayLinks(links: links, onAdd: onEdit),
              ),
              // Your wishlist (`YourWishlist`, V2BdayWishMine; bday-2,
              // Builds 1), for every group, after How friends pay you.
              const YourWishlist(
                padding: EdgeInsets.only(top: AppSpacing.space5),
              ),
              if (oneOff case final oneOff?)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space5),
                  child: oneOff,
                ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space5),
                child: AppListGroup(
                  children: [
                    if (inGroup != null)
                      AppListRow(
                        kind: AppListRowKind.setting,
                        leading: const AppRowIcon(AppIcons.tabCrew),
                        title: inGroup.name,
                        subtitle: _groupLine(strings, inGroup),
                        onTap: onOpenGroup,
                      ),
                    AppListRow(
                      kind: AppListRowKind.setting,
                      leading: const AppRowIcon(AppIcons.tabCrew),
                      title: strings.yourGroupsTitle,
                      subtitle: names.isEmpty ? null : names,
                      onTap: onOpenGroups,
                    ),
                    AppListRow(
                      kind: AppListRowKind.setting,
                      leading: const AppRowIcon(AppIcons.link),
                      title: strings.webAnswersRow,
                      subtitle: strings.webAnswersRowDetail,
                      onTap: onWebAnswers,
                    ),
                    AppListRow(
                      kind: AppListRowKind.setting,
                      leading: const AppRowIcon(AppIcons.settings),
                      title: strings.youSettings,
                      subtitle: strings.youSettingsDetail,
                      onTap: onOpenSettings,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _groupLine(AppLocalizations strings, CrewGroup group) {
    final owner = group.owner;
    final count = group.members.length;
    if (owner == null) return strings.crewMemberCount(count);
    return owner.id == me.id
        ? strings.youGroupLineYours(count)
        : strings.youGroupLine(count, owner.firstName);
  }
}
