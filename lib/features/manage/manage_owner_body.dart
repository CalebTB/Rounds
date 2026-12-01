import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../crew/crew_roster.dart';
import 'manage_header.dart';
import 'manage_member_row.dart';
import 'manage_off_row.dart';

/// Group settings for its owner (MvpManage, MvpManagePhoto): the header,
/// whose mark opens the photo's action sheet; Group name, which opens the
/// rename sheet; Group photo with Add, or Change once there is one;
/// Transfer ownership; and Leave group turned off with "Transfer ownership
/// first.". Then "Members", `space-5` under them: you first with the Owner
/// tag, then everyone by name, each with Remove.
///
/// Alone in the group there is nobody to hand it to, so Transfer ownership
/// is turned off too.
class ManageOwnerBody extends StatelessWidget {
  const ManageOwnerBody({
    super.key,
    required this.group,
    required this.personId,
    required this.onRename,
    required this.onPhoto,
    required this.onTransfer,
    required this.onRemove,
  });

  final CrewGroup group;
  final String personId;
  final VoidCallback onRename;
  final VoidCallback onPhoto;
  final VoidCallback onTransfer;
  final void Function(CrewMember member) onRemove;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final hasPhoto = group.photoPath != null;
    final alone = group.members.length <= 1;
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
                      ),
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
                        ),
                      ManageOffRow(
                        title: strings.manageLeave,
                        detail: strings.manageLeaveOwnerDetail,
                        icon: AppIcons.leave,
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
