import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/tab_of_page.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'crew_providers.dart';
import 'invite_body.dart';
import 'invite_new_code.dart';

/// Invite to group (MvpCrewInvite, MvpCrewInviteNew): the QR, the code with
/// Copy, Text it, Share, and Make a new link, which shows the new QR and
/// code here. No Link row (Caleb, Dec 9). Pushed inside the tab it was opened from,
/// keeping the tab bar, with back to that tab: Crew's Invite in Crew
/// (decision 1), Home's Invite buttons in Home (Caleb, Dec 5).
///
/// The code is asked for each time the screen opens, so one that ran out
/// while it was closed is replaced. While it comes, the Code row shows its
/// skeleton; if it can't be had, the error state with Try again.
class InviteScreen extends ConsumerWidget {
  const InviteScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final groupId = ref.watch(currentGroupIdProvider);
    final tab = tabOfPage(context);
    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: tab.label(strings),
        onBack: () => context.canPop() ? context.pop() : context.go(tab.path),
      ),
      body: groupId == null
          ? const InviteBody(groupName: null, invite: null)
          : _InviteLoad(key: ValueKey(groupId), groupId: groupId),
    );
  }
}

class _InviteLoad extends ConsumerWidget {
  const _InviteLoad({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final group = ref.watch(crewGroupProvider(groupId));
    final invite = ref.watch(groupInviteProvider(groupId));
    final made = ref.watch(inviteNewCodeProvider(groupId)).made;
    final groupFailed = group.hasError && !group.hasValue;
    final inviteFailed = invite.hasError && !invite.hasValue;
    final failed = groupFailed || inviteFailed;
    return LoadView(
      hasContent: group.hasValue && invite.hasValue,
      failed: failed,
      // Once something failed, only its own retry counts as working.
      working: failed
          ? (groupFailed && group.isLoading) ||
                (inviteFailed && invite.isLoading)
          : group.isLoading || invite.isLoading,
      content: (context) => InviteBody(
        groupName: group.requireValue.name,
        invite: made ?? invite.requireValue,
        groupId: groupId,
      ),
      loading: (context) =>
          InviteBody(groupName: group.value?.name, invite: invite.value),
      failure: (context, {required onRetry, required retrying}) =>
          AppCenteredBody(
            child: ErrorState(
              title: strings.inviteLoadFailedTitle,
              message: strings.inviteLoadFailedMessage,
              retrying: retrying,
              onRetry: onRetry,
            ),
          ),
      // Whatever isn't here yet: what failed, or what ran too long.
      onRetry: () {
        if (!group.hasValue) ref.invalidate(crewGroupProvider(groupId));
        if (!invite.hasValue) ref.invalidate(groupInviteProvider(groupId));
      },
    );
  }
}
