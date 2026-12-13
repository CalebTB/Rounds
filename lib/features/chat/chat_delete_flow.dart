import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_confirm_sheet.dart';
import 'chat_providers.dart';
import 'chat_repository.dart';
import 'chat_room.dart';

/// Delete, from the menu on your own message (MvpChatMenuOwn): asks first
/// (MvpChatDelete), then deletes it for everyone (`ChatRepository.delete`)
/// and calls [onDeleted], so the thread reads again. A message already
/// gone counts as deleted. When it doesn't go through, a problem toast in
/// the nearest `ToastHost` says so, with Retry, which deletes again
/// without asking twice.
Future<void> askAndDeleteChatMessage(
  BuildContext context, {
  required ChatRoom room,
  required String messageId,
  required VoidCallback onDeleted,
}) async {
  // The app's own container, the words and the toasts, which outlive the
  // sheet.
  final container = ProviderScope.containerOf(context, listen: false);
  final strings = AppLocalizations.of(context);
  final toasts = ToastHost.maybeOf(context);
  final delete = await askToConfirmChatAction(
    context,
    title: strings.chatDeleteTitle,
    message: strings.chatDeleteMessage,
    confirmLabel: strings.chatDeleteConfirm,
    tone: AppButtonTone.danger,
  );
  if (!delete) return;
  await _delete(container, strings, toasts, room, messageId, onDeleted);
}

Future<void> _delete(
  ProviderContainer container,
  AppLocalizations strings,
  ToastController? toasts,
  ChatRoom room,
  String messageId,
  VoidCallback onDeleted,
) async {
  try {
    await container.read(chatRepositoryProvider).delete(room, messageId);
  } on ChatFailure catch (failure) {
    if (failure.kind != ChatFailureKind.notFound) {
      toasts?.show(
        AppToastMessage.problem(
          strings.chatDeleteFailed,
          onRetry: () =>
              _delete(container, strings, toasts, room, messageId, onDeleted),
        ),
      );
      return;
    }
  }
  onDeleted();
}
