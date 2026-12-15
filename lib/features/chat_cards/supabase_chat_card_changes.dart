import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// What can change an event's card in the chat (Chat piece 5), from
/// Supabase Realtime: an answer to the event in `rsvps`, and a line in
/// the event's own chat in `event_messages`, which is how a cancel or a
/// picked day shows (the `events` row itself isn't in the publication).
/// Both are in `supabase_realtime`, and Realtime checks each table's
/// select policy, so a phone hears only an event it can see.
///
/// As the event page's answers (`SupabaseAnswerChanges`): the stream
/// opens its own channel when listened to and removes it when let go,
/// fires each time the channel joins, and is quiet while it can't.
/// Inserts and updates are heard, by `event_id`.
class SupabaseChatCardChanges {
  SupabaseChatCardChanges(this._client);

  final SupabaseClient _client;

  static const _answers = 'rsvps';
  static const _lines = 'event_messages';

  /// Each channel's own topic, so two cards never share one.
  static var _opened = 0;

  /// Changes to the event with [eventId].
  Stream<void> forEvent(String eventId) {
    RealtimeChannel? channel;
    late final StreamController<void> changes;
    changes = StreamController<void>(
      onListen: () {
        void changed(PostgresChangePayload _) {
          if (!changes.isClosed) changes.add(null);
        }

        final ofEvent = PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'event_id',
          value: eventId,
        );
        final opened = _client.channel('chat-card:$eventId:${++_opened}');
        for (final event in [
          PostgresChangeEvent.insert,
          PostgresChangeEvent.update,
        ]) {
          opened.onPostgresChanges(
            event: event,
            schema: 'public',
            table: _answers,
            filter: ofEvent,
            callback: changed,
          );
        }
        opened.onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: _lines,
          filter: ofEvent,
          callback: changed,
        );
        channel = opened
          ..subscribe((status, _) {
            // Joined, or joined again: something may have changed since
            // the card last read.
            if (status == RealtimeSubscribeStatus.subscribed &&
                !changes.isClosed) {
              changes.add(null);
            }
          });
      },
      onCancel: () async {
        final open = channel;
        channel = null;
        if (open != null) await _client.removeChannel(open);
      },
    );
    return changes.stream;
  }
}
