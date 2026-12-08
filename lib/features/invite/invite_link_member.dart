import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/navigation/group_landing.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../crew/group_mark.dart';
import 'invite_link_frame.dart';
import 'invite_link_outcome.dart';

/// Someone opened an invite to a group they are in already
/// (MvpInviteMember): "You're already in" it, with nothing else to do,
/// and Open `<group>`, which switches to it when another group is
/// selected (Sprint 16) and opens its Home.
///
/// The group's photo comes from its crew; the invite's own name stands in
/// until it is read.
class InviteLinkMember extends ConsumerWidget {
  const InviteLinkMember({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  /// The invite's group, one of the signed-in person's.
  final String groupId;
  final String groupName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final group = ref.watch(crewGroupProvider(groupId)).value;
    final name = group?.name ?? groupName;
    return InviteLinkFrame(
      middle: InviteLinkOutcome(
        picture: GroupMark(
          name: name,
          photoPath: group?.photoPath,
          groupId: groupId,
        ),
        title: strings.invitePreviewMemberTitle(name),
        message: strings.invitePreviewMemberMessage,
        actions: [
          AppButton(
            label: strings.invitePreviewOpenGroup(name),
            size: AppButtonSize.medium,
            onPressed: () {
              // The tabs aren't under this screen: Home opens on the group.
              selectGroup(ref.read, groupId);
              context.go(AppRoutes.home);
            },
          ),
        ],
      ),
    );
  }
}
