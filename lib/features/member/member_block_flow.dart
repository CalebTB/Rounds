import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'member_block_controller.dart';
import 'member_confirm_sheet.dart';

/// Block, from a member's More menu: asks first (MvpMemberBlock), "Block
/// Alex?", with what it means and that [name] isn't told, then blocks
/// them (`MemberBlockController`). Once it saves, the profile shows the
/// Blocked banner (MvpMemberBlocked); no toast says so. When it doesn't, a
/// problem toast in [toasts] says so, with Retry, which sends it again
/// without asking twice.
Future<void> askAndBlockMember(
  BuildContext context, {
  required MemberPair pair,
  required String name,
  required String groupName,
  required ToastController? toasts,
}) async {
  // The app's own container and the words, which outlive the sheet.
  final container = ProviderScope.containerOf(context, listen: false);
  final strings = AppLocalizations.of(context);
  final block = await askToConfirmMemberAction(
    context,
    title: strings.memberBlockTitle(name),
    message: strings.memberBlockMessage(name, groupName),
    confirmLabel: strings.memberBlockAction(name),
  );
  if (!block) return;
  await _block(container, strings, pair, name, toasts);
}

/// Unblock, from the Blocked banner: no asking, as the board has it. The
/// banner folds away once it saves; when it doesn't, a problem toast in
/// [toasts] says so, with Retry.
Future<void> unblockMember(
  BuildContext context, {
  required MemberPair pair,
  required String name,
  required ToastController? toasts,
}) {
  final container = ProviderScope.containerOf(context, listen: false);
  final strings = AppLocalizations.of(context);
  return _unblock(container, strings, pair, name, toasts);
}

Future<void> _block(
  ProviderContainer container,
  AppLocalizations strings,
  MemberPair pair,
  String name,
  ToastController? toasts,
) async {
  final outcome = await container
      .read(memberBlockProvider(pair).notifier)
      .block();
  if (outcome != BlockOutcome.failed) return;
  toasts?.show(
    AppToastMessage.problem(
      strings.memberBlockFailed(name),
      onRetry: () => _block(container, strings, pair, name, toasts),
    ),
  );
}

Future<void> _unblock(
  ProviderContainer container,
  AppLocalizations strings,
  MemberPair pair,
  String name,
  ToastController? toasts,
) async {
  final outcome = await container
      .read(memberBlockProvider(pair).notifier)
      .unblock();
  if (outcome != BlockOutcome.failed) return;
  toasts?.show(
    AppToastMessage.problem(
      strings.memberUnblockFailed(name),
      onRetry: () => _unblock(container, strings, pair, name, toasts),
    ),
  );
}
