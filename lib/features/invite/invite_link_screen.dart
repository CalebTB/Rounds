import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/setup/joined_group_ids.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/setup/setup_stage.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'invite_link_expired.dart';
import 'invite_link_add.dart';
import 'invite_link_frame.dart';
import 'invite_link_live.dart';
import 'invite_link_member.dart';
import 'invite_link_waiting.dart';
import 'invite_preview.dart';
import 'invite_providers.dart';
import 'invite_repository.dart';
import 'invite_sheet.dart';
import 'pending_invite.dart';
import 'seen_invite.dart';

/// An invite link (Sprint 13): the group and Join (MvpInvite), the Make
/// your account sheet over it (MvpInviteSheet), expired (MvpInviteExpired),
/// already a member (MvpInviteMember) and, for someone in another group,
/// Join it too (V2InviteJoin, Sprint 16), which keeps their groups. At `AppRoutes.inviteLink(code)`, signed in or out.
///
/// It waits quietly while the invite, or who is signed in, is looked up,
/// and shows the error state with Try again when the invite can't be.
class InviteLinkScreen extends ConsumerWidget {
  const InviteLinkScreen({super.key, required this.code});

  /// Upper case, as `InviteLinks.codeIn` read it.
  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final stage = ref.watch(setupStageProvider);
    final preview = ref.watch(invitePreviewProvider(code));
    // A live invite is remembered for Join or start's code field; an
    // expired one is forgotten (decision 16).
    ref.listen(invitePreviewProvider(code), (_, next) {
      final seen = ref.read(seenInviteProvider.notifier);
      switch (next.value) {
        case InviteLive():
          unawaited(seen.remember(code));
        case InviteExpired() || InviteUnknown():
          if (ref.read(seenInviteProvider) == code) unawaited(seen.forget());
        case null:
          break;
      }
    });
    final checking = stage == SetupStage.checking;
    final Widget body;
    if (stage == SetupStage.failed) {
      final gate = ref.watch(setupGateProvider);
      body = InviteLinkFrame(
        middle: ErrorState(
          title: strings.setupFailedTitle,
          message: strings.setupFailedMessage,
          retrying: gate.isLoading,
          onRetry: () => ref.read(setupGateProvider.notifier).retry(),
        ),
      );
    } else {
      body = LoadView(
        hasContent: preview.hasValue && !checking,
        failed: preview.hasError && !preview.hasValue,
        working: preview.isLoading || checking,
        content: (context) =>
            _Shown(code: code, preview: preview.requireValue, stage: stage),
        loading: (context) => const InviteLinkWaiting(),
        failure: (context, {required onRetry, required retrying}) {
          final tooMany =
              preview.error is InviteFailure &&
              (preview.error! as InviteFailure).problem ==
                  InviteProblem.tooManyTries;
          return InviteLinkFrame(
            middle: ErrorState(
              title: tooMany
                  ? strings.invitePreviewTooManyTitle
                  : strings.invitePreviewLoadFailedTitle,
              message: tooMany
                  ? strings.invitePreviewTooManyMessage
                  : strings.invitePreviewLoadFailedMessage,
              retrying: retrying,
              onRetry: onRetry,
            ),
          );
        },
        onRetry: () => ref.invalidate(invitePreviewProvider(code)),
      );
    }
    return Scaffold(
      body: AppScreen(topBar: const AppTopBar.brand(), body: body),
    );
  }
}

/// What the invite shows once it, and who is looking, are known.
class _Shown extends ConsumerWidget {
  const _Shown({
    required this.code,
    required this.preview,
    required this.stage,
  });

  final String code;
  final InvitePreview preview;
  final SetupStage stage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupId = ref.watch(currentGroupIdProvider);
    final groupIds = ref.watch(joinedGroupIdsProvider);
    return switch (preview) {
      final InviteLive live when stage == SetupStage.ready =>
        groupId == null
            ? const InviteLinkWaiting()
            : groupIds.contains(live.groupId)
            ? InviteLinkMember(groupId: live.groupId, groupName: live.groupName)
            : InviteLinkAdd(code: code, invite: live, groupId: groupId),
      final InviteLive live => InviteLinkLive(
        invite: live,
        accountFirst: stage == SetupStage.signedOut,
        onJoin: () => _join(context, ref, live),
      ),
      InviteExpired(:final inviterName) => InviteLinkExpired(
        inviterName: inviterName,
        stage: stage,
      ),
      InviteUnknown() => InviteLinkExpired(inviterName: null, stage: stage),
    };
  }

  /// Keeps the code for after the account is made, or for the router to
  /// take a signed-in person on with; then, signed out, the sheet.
  Future<void> _join(
    BuildContext context,
    WidgetRef ref,
    InviteLive live,
  ) async {
    final signedOut = ref.read(currentPersonProvider) == null;
    await ref.read(pendingInviteProvider.notifier).set(code);
    if (!signedOut || !context.mounted) return;
    await showInviteSheet(context, code: code, groupName: live.groupName);
  }
}
