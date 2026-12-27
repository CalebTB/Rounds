import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_message.dart';
import 'chat_thread_controller.dart';

/// Reacting from the thread (chat piece 1, Builds 3 and 7): a light
/// haptic as you react, the change shown at once by the thread's state,
/// and "Couldn't save your reaction" in the nearest toast host when the
/// server didn't take it, the message back as it was. Offline it does
/// nothing at all (`chatCanReactProvider`).
///
/// It works on the app's own container, not a widget's, so a toast's
/// Retry still works once the message has scrolled away.
class ChatReacting {
  ChatReacting.of(BuildContext context, this.room)
    : _app = ProviderScope.containerOf(context, listen: false);

  final ProviderContainer _app;

  /// The chat the reactions are in.
  final ChatRoom room;

  bool get _can => _app.read(chatCanReactProvider);

  ChatThreadController get _thread =>
      _app.read(chatThreadProvider(room).notifier);

  /// Picks [reaction] on [message] from the hold row: gives it, swaps
  /// yours for it, or, when it is yours ([viewerId]'s), takes it back.
  Future<void> pick(
    BuildContext context,
    ChatMessage message,
    ChatReaction reaction,
    String? viewerId,
  ) {
    final mine = message.reactions.of(viewerId);
    return _set(context, message.id, mine == reaction ? null : reaction);
  }

  /// Gives [message] an emoji picked from the keyboard behind the seventh
  /// spot (limits-1): yours becomes it, whatever yours was. [context] is
  /// null when the row that asked left the thread while the emoji flew:
  /// the emoji is still given, and only a failure's toast is lost.
  Future<void> give(
    BuildContext? context,
    ChatMessage message,
    EmojiReaction emoji,
  ) => _set(context, message.id, emoji);

  /// A double tap: Like, unless [viewerId] already gave it Like, which
  /// stays (Motion 39, "Double tap is always thumbs up").
  Future<void> like(
    BuildContext context,
    ChatMessage message,
    String? viewerId,
  ) async {
    if (message.reactions.of(viewerId) == ChatReaction.like) return;
    await _set(context, message.id, ChatReaction.like);
  }

  /// Takes yours on [message] back, from Who reacted.
  Future<void> takeBack(BuildContext context, ChatMessage message) =>
      _set(context, message.id, null);

  /// Makes yours on the message [reaction], or none; Retry on its toast
  /// asks the same again.
  Future<void> _set(
    BuildContext? context,
    String messageId,
    ChatReaction? reaction,
  ) async {
    if (!_can) return;
    HapticFeedback.lightImpact();
    final went = reaction == null
        ? await _thread.takeBack(messageId)
        : await _thread.react(messageId, reaction);
    if (went || context == null || !context.mounted || !_can) return;
    ToastHost.maybeOf(context)?.show(
      AppToastMessage.problem(
        AppLocalizations.of(context).chatReactFailed,
        onRetry: () => _set(context, messageId, reaction),
      ),
    );
  }
}
