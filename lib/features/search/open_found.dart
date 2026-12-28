import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_past.dart';
import '../chat/chat_room.dart';
import '../chat/chat_thread_controller.dart';
import '../events/events_providers.dart';
import 'search_results.dart';

/// Opens a found event's page over the search of [groupId] (Motion 10's
/// push): its back reads "Search" and comes back to the results as they
/// were left (`EventTab.overSearch`).
void openFoundEvent(
  BuildContext context, {
  required String groupId,
  required String eventId,
}) => unawaited(
  context.push(AppRoutes.eventOn(AppRoutes.search(groupId), eventId)),
);

/// Opens found messages in their chats, over one search page.
///
/// The chat reads the messages around the one found before it slides in,
/// so it is there already as it comes (Motion 77 · A result opens), and
/// its back comes back to the results as they were left. While one is
/// being opened, a tap on another does nothing.
class FoundMessageOpener {
  bool _opening = false;

  /// What is held for the chat being opened or open, until it closes: its
  /// own screen has it by then.
  List<ProviderSubscription<Object?>> _held = const [];

  /// The search page has closed.
  void dispose() => _letGo(_held);

  void _letGo(List<ProviderSubscription<Object?>> held) {
    for (final hold in held) {
      hold.close();
    }
    if (identical(held, _held)) _held = const [];
  }

  /// Opens [message], found in the group [groupId]. When it isn't there
  /// anymore a toast on the search page says so and the results stay as
  /// they are (V2SearchGone); when the chat can't be read a toast offers to
  /// try again.
  Future<void> open(
    BuildContext context, {
    required String groupId,
    required FoundMessage message,
  }) async {
    if (_opening) return;
    _opening = true;
    final container = ProviderScope.containerOf(context, listen: false);
    final eventId = message.eventId;
    final room = eventId == null
        ? ChatRoom.group(groupId)
        : ChatRoom.event(eventId);
    final thread = chatThreadProvider(room);
    _letGo(_held);
    final held = _held = [
      container
          .read(chatPastAsksProvider)
          .around(room, () => container.listen(thread, (_, _) {})),
      if (eventId != null)
        container.listen(eventDetailProvider(eventId), (_, _) {}),
    ];
    final chat = container.read(thread.notifier);
    // Not once they have gone on to something else, an event, a place or
    // back: nothing opens over it.
    bool wanted() =>
        context.mounted && (ModalRoute.of(context)?.isCurrent ?? true);
    try {
      final found = await chat.showAround(message.id, wanted: wanted);
      if (found == ChatFound.shown && eventId != null) {
        await _read(container.read(eventDetailProvider(eventId).future));
      }
      if (!context.mounted || !wanted()) {
        // Gone while its event was read: the chat, if another screen has
        // it open too, goes back to its newest.
        if (found == ChatFound.shown) chat.leavePast();
        return _letGo(held);
      }
      switch (found) {
        case ChatFound.shown:
          FocusManager.instance.primaryFocus?.unfocus();
          unawaited(
            context
                .push<void>(
                  AppRoutes.foundInChat(
                    groupId,
                    messageId: message.id,
                    eventId: eventId,
                  ),
                )
                .whenComplete(() => _letGo(held)),
          );
        case ChatFound.gone:
          _letGo(held);
          ToastHost.maybeOf(context)?.show(
            AppToastMessage.confirm(
              AppLocalizations.of(context).searchMessageGone,
            ),
          );
        case ChatFound.failed:
          _letGo(held);
          ToastHost.maybeOf(context)?.show(
            AppToastMessage.problem(
              AppLocalizations.of(context).chatLoadFailedTitle,
              onRetry: () {
                if (!context.mounted) return;
                unawaited(open(context, groupId: groupId, message: message));
              },
            ),
          );
      }
    } finally {
      _opening = false;
    }
  }

  /// [event] read, or not: the chat says so itself when it can't be.
  static Future<void> _read(Future<Object?> event) async {
    try {
      await event;
    } on Exception {
      return;
    }
  }
}
