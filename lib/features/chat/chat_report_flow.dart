import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_confirm_sheet.dart';
import 'chat_providers.dart';
import 'chat_repository.dart';
import 'chat_room.dart';

/// Report, from the menu on a friend's message (MvpChatMenu): asks first,
/// naming its sender, [senderName] (MvpChatReport), then reports it
/// (`ChatRepository.report`) and calls [onReported], so the thread shows
/// "You reported this message" in its place (MvpChatReported). The sender
/// isn't told.
///
/// When it doesn't go through, a problem toast in the nearest `ToastHost`
/// says so, with Retry, which reports again without asking twice. When the
/// message is gone, deleted or from someone just blocked, the toast says
/// so and [onGone] lets the thread read again at once; its Retry reads
/// again too, as there is nothing left to report.
Future<void> askAndReportChatMessage(
  BuildContext context, {
  required ChatRoom room,
  required String messageId,
  required String senderName,
  required VoidCallback onReported,
  required VoidCallback onGone,
}) async {
  // The app's own container, the words and the toasts, which outlive the
  // sheet.
  final container = ProviderScope.containerOf(context, listen: false);
  final strings = AppLocalizations.of(context);
  final toasts = ToastHost.maybeOf(context);
  final report = await askToConfirmChatAction(
    context,
    title: strings.chatReportTitle,
    message: strings.chatReportMessage(AppConfig.appName, senderName),
    confirmLabel: strings.chatReportConfirm,
    tone: AppButtonTone.primary,
  );
  if (!report) return;
  await _report(
    container,
    strings,
    toasts,
    room,
    messageId,
    onReported: onReported,
    onGone: onGone,
  );
}

Future<void> _report(
  ProviderContainer container,
  AppLocalizations strings,
  ToastController? toasts,
  ChatRoom room,
  String messageId, {
  required VoidCallback onReported,
  required VoidCallback onGone,
}) async {
  try {
    await container.read(chatRepositoryProvider).report(room, messageId);
  } on ChatFailure catch (failure) {
    if (failure.kind == ChatFailureKind.notFound) {
      onGone();
      toasts?.show(
        AppToastMessage.problem(strings.chatMessageGone, onRetry: onGone),
      );
      return;
    }
    toasts?.show(
      AppToastMessage.problem(
        strings.chatReportFailed,
        onRetry: () => _report(
          container,
          strings,
          toasts,
          room,
          messageId,
          onReported: onReported,
          onGone: onGone,
        ),
      ),
    );
    return;
  }
  onReported();
}
