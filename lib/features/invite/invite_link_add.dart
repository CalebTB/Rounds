import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../crew/group_mark.dart';
import 'invite_add_controller.dart';
import 'invite_link_frame.dart';
import 'invite_link_outcome.dart';
import 'invite_link_waiting.dart';
import 'invite_preview.dart';

/// An invite to another group, opened by someone already in a group
/// (V2InviteJoin, Sprint 16): "Join Work Friends?", who invited them, how
/// many are in it, and that they stay in the group they're in. "Join
/// `<group>`" adds it, keeping the others, and opens its Home; Not now goes
/// back to the group they were in.
///
/// It names their selected group, read from its crew, so it waits for
/// that. A join that can't reach the server says so in place of the
/// message, and Join tries again.
class InviteLinkAdd extends ConsumerWidget {
  const InviteLinkAdd({
    super.key,
    required this.code,
    required this.invite,
    required this.groupId,
  });

  final String code;
  final InviteLive invite;

  /// The signed-in person's selected group.
  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final crew = ref.watch(crewGroupProvider(groupId));
    final adding = ref.watch(inviteAddProvider);
    final group = crew.value;
    if (group == null) {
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
    final name = invite.groupName;
    final joining = adding == InviteAddState.joining;
    Future<void> join() async {
      final router = GoRouter.of(context);
      final entered = await ref.read(inviteAddProvider.notifier).join(code);
      if (entered != null) router.go(AppRoutes.home);
    }

    return InviteLinkFrame(
      middle: InviteLinkOutcome(
        picture: GroupMark(name: name, photoPath: null),
        title: strings.inviteJoinTitle(name),
        message: adding == InviteAddState.unreachable
            ? strings.inviteJoinFailed(name)
            : strings.inviteJoinMessage(
                invite.inviterName,
                invite.memberCount,
                group.name,
              ),
        actions: [
          AppButton(
            label: strings.invitePreviewJoin(name),
            size: AppButtonSize.medium,
            loading: joining,
            loadingLabel: strings.joinJoining,
            onPressed: joining ? null : join,
          ),
          AppButton(
            label: strings.inviteJoinNotNow,
            size: AppButtonSize.medium,
            tone: AppButtonTone.quiet,
            onPressed: joining ? null : () => context.go(AppRoutes.home),
          ),
        ],
      ),
    );
  }
}
