import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../crew/crew_roster.dart';
import '../group_theme/group_theme_manage_row.dart';
import '../nudge_voice/nudge_voice_row.dart';
import '../photos/album/album_manage_row.dart';
import '../plus/manage/manage_plus_row.dart';
import 'manage_controller.dart';
import 'manage_header.dart';
import 'manage_leave_row.dart';
import 'manage_member_row.dart';
import 'manage_mute_row.dart';
import 'manage_nudges_row.dart';
import 'manage_off_row.dart';
import 'manage_working.dart';

/// Group settings for its owner (MvpManage, MvpManagePhoto): the header,
/// whose mark opens the photo's action sheet; Group name, which opens the
/// rename sheet; Group photo with Add, or Change once there is one; Theme,
/// for a group with Rounds+ (`GroupThemeManageRow`, V2ThemeSettings);
/// Transfer ownership; Album, for a group that has or has had Rounds+
/// (`AlbumManageRow`, V2AlbumManage, photos-1); Mute this group
/// (`ManageMuteRow`, V2ManageMute);
/// Nudges (`ManageNudgesRow`, V2NudgeDown); Nudge voice, while the group
/// has Rounds+ (`NudgeVoiceRow`, V2NudgeVoiceRow);
/// Leave group turned off with "Transfer ownership first."; and Delete
/// group (Caleb, Dec 10), turned off with "Settle up first." while anything
/// in the group is still owed on ([owed]). Then "Members", `space-5` under
/// them: you first with the Owner tag, then everyone by name, each with
/// Remove.
///
/// Alone in the group there is nobody to hand it to, so Transfer ownership
/// is turned off too.
///
/// While [work] is on its way its row shows it: the loader in place of the
/// chevron on Group name, Group photo or Transfer ownership, and "Removing"
/// on that member's Remove (Caleb, Dec 1).
class ManageOwnerBody extends StatelessWidget {
  const ManageOwnerBody({
    super.key,
    required this.group,
    required this.personId,
    this.work,
    required this.onRename,
    required this.onPhoto,
    required this.onTransfer,
    required this.onRemove,
    required this.onDelete,
    this.owed = false,
  });

  final CrewGroup group;
  final String personId;

  /// The change on its way, if any.
  final ManageWork? work;
  final VoidCallback onRename;
  final VoidCallback onPhoto;
  final VoidCallback onTransfer;
  final void Function(CrewMember member) onRemove;
  final VoidCallback onDelete;

  /// Whether a cost in the group is still owed on, so it can't be deleted
  /// yet. False until known: the server refuses a delete it is owed on.
  final bool owed;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final hasPhoto = group.photoPath != null;
    final alone = group.members.length <= 1;
    Widget? working(ManageJob job) =>
        work?.job == job ? const ManageWorking() : null;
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
                    line: strings.manageYouOwn(group.members.length),
                    onPhoto: onPhoto,
                    photoLabel: hasPhoto
                        ? strings.manageChangePhotoLabel
                        : strings.manageAddPhotoLabel,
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
                        onTap: onRename,
                        inPlaceOfChevron: working(ManageJob.rename),
                      ),
                      AppListRow(
                        title: strings.manageGroupPhoto,
                        kind: AppListRowKind.setting,
                        trailing: AppRowValue(
                          hasPhoto
                              ? strings.manageChangePhoto
                              : strings.manageAddPhoto,
                        ),
                        onTap: onPhoto,
                        inPlaceOfChevron: working(ManageJob.photo),
                      ),
                      GroupThemeManageRow(groupId: group.id, opens: true),
                      if (alone)
                        ManageOffRow(
                          title: strings.manageTransfer,
                          detail: strings.manageTransferDetail,
                        )
                      else
                        AppListRow(
                          title: strings.manageTransfer,
                          subtitle: strings.manageTransferDetail,
                          kind: AppListRowKind.setting,
                          onTap: onTransfer,
                          inPlaceOfChevron: working(ManageJob.transfer),
                        ),
                      AlbumManageRow(groupId: group.id),
                      ManageMuteRow(groupId: group.id, groupName: group.name),
                      ManageNudgesRow(groupId: group.id),
                      NudgeVoiceRow(groupId: group.id),
                      ManageOffRow(
                        title: strings.manageLeave,
                        detail: strings.manageLeaveOwnerDetail,
                        icon: AppIcons.leave,
                      ),
                      if (owed)
                        ManageOffRow(
                          title: strings.manageDelete,
                          detail: strings.manageDeleteOwedDetail,
                          icon: AppIcons.trash,
                        )
                      else
                        ManageLeaveRow(
                          label: strings.manageDelete,
                          icon: AppIcons.trash,
                          leaving: work?.job == ManageJob.delete,
                          onTap: onDelete,
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.space5),
                    child: AppListGroup(
                      label: strings.crewMembersHeading,
                      children: [
                        for (final member in crewRoster(group, personId))
                          ManageMemberRow(
                            member: member,
                            isYou: member.id == personId,
                            removing:
                                work?.job == ManageJob.remove &&
                                work?.memberId == member.id,
                            onRemove: () => onRemove(member),
                          ),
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
