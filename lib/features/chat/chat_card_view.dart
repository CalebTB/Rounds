import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat_poll/chat_poll_failure.dart';
import '../chat_poll/chat_poll_providers.dart';
import '../chat_poll/chat_poll_view.dart';
import '../crew/crew_group.dart';
import '../event/event_when_words.dart';
import '../headcount/headcount_card.dart';
import '../headcount/headcount_event_card.dart';
import '../headcount/headcount_failure.dart';
import '../headcount/headcount_providers.dart';
import '../headcount/make_headcount_event.dart';
import '../photos/ask/event_photo_ask_card.dart';
import 'chat_held_message.dart';
import 'chat_message.dart';
import 'chat_rows.dart';
import 'chat_thread_view.dart' show ChatSender;

/// A card in a chat's thread (Chat piece 2): a crew chat's headcount
/// (`HeadcountCard`), held as any message is, or the event a headcount
/// became (`HeadcountEventCard`), which opens its event; or a poll in
/// either chat (`ChatPollView`), held as a headcount is; or, in an
/// event's, a card Rounds posts about its photos (`EventPhotoAskCard`,
/// photos-2), which is nobody's and so can't be held.
///
/// Holding a headcount or a poll opens the hold menu with the card lifted (Builds
/// 19): the reactions and Reply, Close for whoever asked while it is open,
/// Delete for whoever asked, Report for everyone else, and no Copy.
class ChatCardView extends ConsumerWidget {
  const ChatCardView({
    super.key,
    required this.row,
    required this.crew,
    required this.viewerId,
    required this.zone,
    required this.today,
    required this.senderOf,
    required this.onReply,
    required this.onChanged,
    required this.toNewest,
  });

  final ChatCardRow row;

  /// The group whose chat it is: the crew chat's group, or the event's.
  final CrewGroup crew;
  final String? viewerId;
  final PhoneTimeZone zone;
  final CalendarDay today;
  final ChatSender Function(String personId) senderOf;
  final ValueChanged<ChatMessage> onReply;

  /// The thread should read again: a card was deleted, reported, or made
  /// an event.
  final VoidCallback onChanged;

  /// Goes to the thread's newest, where a made event's line and card land
  /// (Motion 43).
  final VoidCallback toNewest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final message = row.message;
    return switch (row.card) {
      ChatHeadcountCard(:final headcountId) => _headcount(
        context,
        ref,
        message,
        headcountId,
      ),
      ChatEventCard(:final eventId) => HeadcountEventCard(
        eventId: eventId,
        crew: crew,
        viewerId: viewerId,
        zone: zone,
        today: today,
      ),
      ChatPollCard(:final pollId) => _poll(context, ref, message, pollId),
      final ChatPhotoCard card => _photos(context, message, card),
    };
  }

  /// Only an event's chat has one (`post_photo_asks`).
  Widget _photos(
    BuildContext context,
    ChatMessage message,
    ChatPhotoCard card,
  ) => switch (message.room) {
    EventChatRoom(:final eventId) => EventPhotoAskCard(
      eventId: eventId,
      card: card,
      crew: crew,
      viewerId: viewerId,
      time: _time(context, message),
      zone: zone,
    ),
    GroupChatRoom() => const SizedBox.shrink(),
  };

  Widget _poll(
    BuildContext context,
    WidgetRef ref,
    ChatMessage message,
    String pollId,
  ) {
    final key = (room: message.room, pollId: pollId);
    final poll = ref.watch(chatPollProvider(key)).value;
    final card = ChatPollView(
      pollId: pollId,
      room: message.room,
      crew: crew,
      askerId: message.authorId,
      viewerId: viewerId,
      time: _time(context, message),
    );
    final canClose = row.own && poll != null && !poll.isClosed;
    return _held(
      message,
      card: card,
      onClose: canClose ? () => unawaited(_closePoll(context, ref, key)) : null,
    );
  }

  /// Close on a poll, from the hold menu: it shows its result at once, and
  /// says so if the server didn't take it, the card back as it was.
  Future<void> _closePoll(
    BuildContext context,
    WidgetRef ref,
    ChatPollKey key,
  ) async {
    final toasts = ToastHost.maybeOf(context);
    final failed = AppLocalizations.of(context).chatPollCloseFailed;
    final problem = await ref.read(chatPollProvider(key).notifier).close();
    if (problem != ChatPollProblem.unreachable) return;
    toasts?.show(
      AppToastMessage.problem(
        failed,
        onRetry: () {
          if (context.mounted) unawaited(_closePoll(context, ref, key));
        },
      ),
    );
  }

  /// [card] held as any message is, lifted in the hold menu in place of a
  /// bubble, with Close when [onClose] is given.
  Widget _held(
    ChatMessage message, {
    required Widget card,
    required VoidCallback? onClose,
  }) => ChatHeldMessage(
    room: message.room,
    message: message,
    own: row.own,
    tail: true,
    viewerId: viewerId,
    senderOf: senderOf,
    onDeleted: onChanged,
    onReported: onChanged,
    onReply: onReply,
    card: IgnorePointer(child: card),
    onCloseCard: onClose,
    child: card,
  );

  String _time(BuildContext context, ChatMessage message) =>
      AppLocalizations.of(context).eventClockTime(
        zone.wallClock(message.sentAt),
        twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
      );

  Widget _headcount(
    BuildContext context,
    WidgetRef ref,
    ChatMessage message,
    String headcountId,
  ) {
    final key = (groupId: crew.id, headcountId: headcountId);
    final headcount = ref.watch(headcountProvider(key)).value;
    void readAgain() {
      onChanged();
      unawaited(ref.read(headcountProvider(key).notifier).readAgain());
    }

    final card = HeadcountCard(
      headcountId: headcountId,
      crew: crew,
      askerId: message.authorId,
      viewerId: viewerId,
      time: _time(context, message),
      today: today,
      onMakeEvent: (headcount) => unawaited(
        makeHeadcountEvent(
          context,
          headcount: headcount,
          crew: crew,
          readAgain: readAgain,
          toNewest: toNewest,
        ),
      ),
    );
    final canClose = row.own && headcount != null && !headcount.isClosed;
    return _held(
      message,
      card: card,
      onClose: canClose
          ? () => unawaited(_close(context, ref, headcountId))
          : null,
    );
  }

  /// Close, from the hold menu: it reads "Closed" at once, and says so if
  /// the server didn't take it, the card back as it was.
  Future<void> _close(
    BuildContext context,
    WidgetRef ref,
    String headcountId,
  ) async {
    final toasts = ToastHost.maybeOf(context);
    final failed = AppLocalizations.of(context).headcountCloseFailed;
    final problem = await ref
        .read(
          headcountProvider((
            groupId: crew.id,
            headcountId: headcountId,
          )).notifier,
        )
        .close();
    if (problem != HeadcountProblem.unreachable) return;
    toasts?.show(
      AppToastMessage.problem(
        failed,
        onRetry: () {
          if (context.mounted) unawaited(_close(context, ref, headcountId));
        },
      ),
    );
  }
}
