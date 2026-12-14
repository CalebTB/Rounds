import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../event/event_when_words.dart';
import '../headcount/headcount_card.dart';
import '../headcount/headcount_event_card.dart';
import '../headcount/headcount_failure.dart';
import '../headcount/headcount_providers.dart';
import '../headcount/make_headcount_event.dart';
import 'chat_held_message.dart';
import 'chat_message.dart';
import 'chat_rows.dart';
import 'chat_thread_view.dart' show ChatSender;

/// A card in a crew chat's thread (Chat piece 2): a headcount
/// (`HeadcountCard`), held as any message is, or the event a headcount
/// became (`HeadcountEventCard`), which opens its event.
///
/// Holding a headcount opens the hold menu with the card lifted (Builds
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

  /// The group whose crew chat it is.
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
    };
  }

  Widget _headcount(
    BuildContext context,
    WidgetRef ref,
    ChatMessage message,
    String headcountId,
  ) {
    final words = AppLocalizations.of(context);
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
      time: words.eventClockTime(
        zone.wallClock(message.sentAt),
        twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
      ),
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
    return ChatHeldMessage(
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
      onCloseCard: canClose
          ? () => unawaited(_close(context, ref, headcountId))
          : null,
      child: card,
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
