import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../crew/next_birthday.dart';
import '../member/member_birthday_card.dart';
import '../member/member_header.dart';
import '../money/pay_links.dart';
import 'you_avatar.dart';
import 'you_pay_links.dart';
import 'you_profile.dart';

/// Your profile in one scroll (MvpYou), laid out as a member's profile is:
/// your header, `space-3` under the top bar and `space-1` in from the
/// screen's margins, your photo or initial beside your name and your group;
/// your birthday card `space-4` under it; "How friends pay you"
/// (`YouPayLinks`), then your group and Settings in one list group, each
/// `space-5` under what is above it.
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
    required this.onOpenSettings,
  });

  final YouProfile profile;

  /// You in your group: your role and your colour.
  final CrewMember me;
  final CrewGroup group;
  final PayLinks links;

  /// Today on this phone's calendar (`PhoneToday.day`).
  final CalendarDay today;
  final VoidCallback onEdit;
  final VoidCallback onOpenGroup;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final shown = CrewMember(
      id: me.id,
      firstName: profile.firstName,
      birthMonth: profile.birthMonth,
      birthDay: profile.birthDay,
      role: me.role,
      joinedAt: me.joinedAt,
      joinOrder: me.joinOrder,
    );
    final owner = group.owner;
    final count = group.members.length;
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
                  groupName: group.name,
                  avatar: YouAvatar(
                    personId: me.id,
                    name: profile.firstName,
                    color: AvatarColor.forJoinOrder(me.joinOrder),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space4),
                child: MemberBirthdayCard(
                  next: NextBirthday.of(
                    month: profile.birthMonth,
                    day: profile.birthDay,
                    today: today,
                  ),
                  today: today,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space5),
                child: YouPayLinks(links: links, onAdd: onEdit),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space5),
                child: AppListGroup(
                  children: [
                    AppListRow(
                      kind: AppListRowKind.setting,
                      leading: const AppRowIcon(AppIcons.tabCrew),
                      title: group.name,
                      subtitle: owner == null
                          ? strings.crewMemberCount(count)
                          : owner.id == me.id
                          ? strings.youGroupLineYours(count)
                          : strings.youGroupLine(count, owner.firstName),
                      onTap: onOpenGroup,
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
}
