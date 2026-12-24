import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/state/no_retry.dart';
import '../bring/data/bring_failure.dart';
import '../bring/models/bring_list.dart';
import '../bring/state/bring_providers.dart';
import '../chat/chat_line.dart';
import '../chat/chat_rows.dart';
import '../events/event_start.dart';
import '../events/events_providers.dart';
import '../money/money_providers.dart';

/// Which thing a grey line names (Chat piece 4): what was made, its id,
/// and the event whose chat the line is in (a bring item is read from that
/// event's list).
@immutable
class MadeLineKey {
  const MadeLineKey({required this.made, required this.madeId, this.eventId});

  factory MadeLineKey.of(ChatMadeRow row) => MadeLineKey(
    made: row.line.made,
    madeId: row.line.madeId,
    eventId: row.message.room.eventId,
  );

  final ChatMade made;
  final String madeId;
  final String? eventId;

  @override
  bool operator ==(Object other) =>
      other is MadeLineKey &&
      other.made == made &&
      other.madeId == madeId &&
      other.eventId == eventId;

  @override
  int get hashCode => Object.hash(made, madeId, eventId);
}

/// What a grey line names, read from the thing itself under its own
/// access rules: a bring item's name, a cost's amount, what it was for and
/// how many share it, or an event's title and start. [opens] is where its
/// link goes: over the chat ([overChat], Motion 52), or inside the tab the
/// chat sits over.
@immutable
class MadeLineReading {
  const MadeLineReading({
    required this.name,
    required this.opens,
    this.overChat = false,
    this.amountCents,
    this.count,
    this.start,
  });

  /// The bring item's name, the cost's "what it was for", or the event's
  /// title.
  final String name;

  /// A cost's total, in cents.
  final int? amountCents;

  /// How many share a cost.
  final int? count;

  /// An event's start, when it has one.
  final EventStart? start;

  /// The route to what was made, under the chat's own path when [overChat],
  /// else under the tab's root.
  final String Function(String under) opens;

  /// Whether the link pushes over the chat, as a bring item and a cost do.
  final bool overChat;
}

/// What the grey line for [key] names, or null when the reader can't see
/// it: a bring item that is gone or a list that is off, a cost they aren't
/// in, an event for a circle they aren't in.
final madeLineReadingProvider = FutureProvider.autoDispose
    .family<MadeLineReading?, MadeLineKey>((ref, key) async {
      try {
        switch (key.made) {
          case ChatMade.bring:
            final eventId = key.eventId;
            if (eventId == null) return null;
            final list = await _listOf(ref, eventId);
            for (final slot in list.slots) {
              if (slot.id == key.madeId) {
                return MadeLineReading(
                  name: slot.label,
                  opens: (chat) =>
                      AppRoutes.bringOverChat(chat, slotId: slot.id),
                  overChat: true,
                );
              }
            }
            return null;
          case ChatMade.cost:
            final cost = await ref.watch(expenseProvider(key.madeId).future);
            return MadeLineReading(
              name: cost.note,
              amountCents: cost.amountCents,
              count: cost.shares.length,
              opens: (chat) => AppRoutes.expenseOverChat(chat, cost.id),
              overChat: true,
            );
          case ChatMade.event:
          case ChatMade.poll:
            final detail = await ref.watch(
              eventDetailProvider(key.madeId).future,
            );
            final event = detail.event;
            return MadeLineReading(
              name: event.title,
              start: event.start,
              opens: (tabRoot) => AppRoutes.eventOn(tabRoot, event.id),
            );
        }
      } on Exception {
        return null;
      }
    }, retry: noAutomaticRetry);

/// [eventId]'s bring list, or the one read before when there is no
/// connection to read it again, so the line keeps its name.
Future<BringList> _listOf(Ref ref, String eventId) async {
  final provider = bringListProvider(eventId);
  try {
    return await ref.watch(provider.future);
  } on BringFailure catch (failure) {
    final held = ref.read(provider).value;
    if (failure.problem != BringProblem.unreachable || held == null) rethrow;
    return held;
  }
}
