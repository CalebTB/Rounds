import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../crew/group_mark.dart';
import 'invite_link_frame.dart';
import 'invite_link_outcome.dart';
import 'invite_link_waiting.dart';

/// Someone already in a group opened an invite (MvpInviteMember): "You're
/// already in" their group, with Open `<group>` to its Home.
///
/// When the invite is for that group ([inviteGroupId] is [groupId]) it
/// says there is nothing else to do. When it is for another (Sprint 13,
/// decision 6) it says Rounds is one group at a time, and names their own
/// group, read from the crew, so it waits for that.
class InviteLinkMember extends ConsumerWidget {
  const InviteLinkMember({
    super.key,
    required this.groupId,
    required this.inviteGroupId,
    required this.inviteGroupName,
  });

  /// The signed-in person's group.
  final String groupId;
  final String inviteGroupId;
  final String inviteGroupName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final crew = ref.watch(crewGroupProvider(groupId));
    final same = groupId == inviteGroupId;
    final group = crew.value;
    if (!same && group == null) {
      if (!crew.hasError) return const InviteLinkWaiting();
      return InviteLinkFrame(
        middle: ErrorState(
          title: strings.invitePreviewLoadFailedTitle,
          message: strings.invitePreviewLoadFailedMessage,
          retrying: crew.isLoading,
          onRetry: () => ref.invalidate(crewGroupProvider(groupId)),
        ),
      );
    }
    // The invite's own name for its group while the crew is still on its
    // way: only the photo waits for it.
    final name = group?.name ?? inviteGroupName;
    return InviteLinkFrame(
      middle: InviteLinkOutcome(
        picture: GroupMark(name: name, photoPath: group?.photoPath),
        title: strings.invitePreviewMemberTitle(name),
        message: same
            ? strings.invitePreviewMemberMessage
            : strings.invitePreviewOtherGroupMessage(AppConfig.appName),
        actions: [
          AppButton(
            label: strings.invitePreviewOpenGroup(name),
            size: AppButtonSize.medium,
            onPressed: () => context.go(AppRoutes.home),
          ),
        ],
      ),
    );
  }
}
