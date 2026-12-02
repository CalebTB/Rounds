import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_outbox_controller.dart';
import 'chat_repository.dart';

/// What the chat screen says when a send of yours didn't go as it should.
///
/// Sent or waiting says nothing: the bubble does. A failed send says
/// nothing either, its "Not sent. Tap to retry." line does, unless the
/// server refused its words, which trying again can't mend. One that can
/// never go is gone from the thread, so a toast says why: the event was
/// cancelled ([onCancelled], when the chat turns read-only), or the event
/// isn't there for you any more. Each toast's Retry is [retry] for
/// refused words, and reads the chat again ([reload]) otherwise.
void sayChatSendResult(
  ChatSendResult? result, {
  required ToastController? toasts,
  required AppLocalizations words,
  required VoidCallback onCancelled,
  required VoidCallback reload,
  required VoidCallback retry,
}) {
  if (result == null) return;
  switch (result) {
    case (outcome: ChatSendOutcome.sent || ChatSendOutcome.waiting, failure: _):
      return;
    case (outcome: ChatSendOutcome.failed, failure: ChatFailureKind.refused):
      toasts?.show(
        AppToastMessage.problem(words.chatSendRefused, onRetry: retry),
      );
    case (outcome: ChatSendOutcome.failed, failure: _):
      return;
    case (outcome: ChatSendOutcome.dropped, failure: ChatFailureKind.cancelled):
      onCancelled();
      toasts?.show(
        AppToastMessage.problem(words.chatSendCancelled, onRetry: reload),
      );
    case (outcome: ChatSendOutcome.dropped, failure: _):
      toasts?.show(
        AppToastMessage.problem(words.chatSendFailed, onRetry: reload),
      );
  }
}
