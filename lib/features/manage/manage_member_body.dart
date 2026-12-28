import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../group_theme/group_theme_manage_row.dart';
import '../group_theme/group_theme_providers.dart';
import '../photos/album/album_manage_row.dart';
import '../plus/manage/manage_plus_row.dart';
import 'manage_header.dart';
import 'manage_leave_row.dart';
import 'manage_mute_row.dart';
import 'manage_nudges_row.dart';

/// Group settings for a member (MvpManageMember): the header, "Jordan owns
/// this group · 8 members"; the group's name, to read only; the Owner row
/// with their face at `avatar-xs` and first name; Theme, to read only, for
/// a group with Rounds+ (`GroupThemeManageRow`, V2ThemeMember); under them,
/// `space-2` down and `space-4` in, "Only the owner can rename the group, change its
/// photo or remove members."; then, `space-5` under it, Album, for a group
/// that has or has had Rounds+ (`AlbumManageRow`, V2AlbumManage,
/// photos-1), Mute this group
/// (`ManageMuteRow`, V2ManageMute), Nudges (`ManageNudgesRow`,
/// V2NudgeDown) and Leave group in
/// `danger` with its icon (`ManageLeaveRow`), which asks first.
class ManageMemberBody extends StatelessWidget {
  const ManageMemberBody({
    super.key,
    required this.group,
    this.leaving = false,
    required this.onLeave,
  });

  final CrewGroup group;

  /// Whether the leave is on its way: the row shows it.
  final bool leaving;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final owner = group.owner;
    final count = group.members.length;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ContentMargins(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.space6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ManageHeader(
                    group: group,
                    line: owner == null
                        ? strings.crewMemberCount(count)
                        : strings.manageOwnedBy(owner.firstName, count),
                  ),
                  ManagePlusRow(groupId: group.id),
                  AppListGroup(
                    children: [
                      AppListRow(
                        title: strings.manageGroupName,
                        kind: AppListRowKind.setting,
                        // A long name's widest word shrinks it rather than break.
                        trailing: WidestWordFits(
                          child: AppRowValue(group.name),
                        ),
                      ),
                      if (owner != null)
                        AppListRow(
                          title: strings.manageOwnerHeading,
                          kind: AppListRowKind.setting,
                          trailing: _OwnerValue(owner: owner),
                        ),
                      GroupThemeManageRow(groupId: group.id, opens: false),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.space4,
                      AppSpacing.space2,
                      AppSpacing.space4,
                      0,
                    ),
                    child: _OnlyOwner(groupId: group.id),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.space5),
                    child: AppListGroup(
                      children: [
                        AlbumManageRow(
                          groupId: group.id,
                          then: ManageMuteRow(
                            groupId: group.id,
                            groupName: group.name,
                          ),
                        ),
                        ManageNudgesRow(groupId: group.id),
                        ManageLeaveRow(onTap: onLeave, leaving: leaving),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// What only the owner can do. It names the theme while the Theme row
/// shows, and says nothing of it in a group without Rounds+.
class _OnlyOwner extends ConsumerWidget {
  const _OnlyOwner({required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final themed = ref.watch(
      groupThemePickProvider(groupId).select((picked) => picked != null),
    );
    return Text(
      themed ? strings.groupThemeOnlyOwner : strings.manageOnlyOwner,
      style: AppTextStyles.footnote.copyWith(color: context.colors.textMuted),
    );
  }
}

/// The owner's face at `avatar-xs` and their first name in `text-muted`,
/// `space-2` apart, ending the Owner row. A long name wraps.
class _OwnerValue extends StatelessWidget {
  const _OwnerValue({required this.owner});

  final CrewMember owner;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        AppAvatar(
          name: owner.firstName,
          color: AvatarColor.forPerson(owner.id),
          personId: owner.id,
          size: AvatarSize.xs,
        ),
        Flexible(child: AppRowValue(owner.firstName)),
      ],
    );
  }
}
