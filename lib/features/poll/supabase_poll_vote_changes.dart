import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Votes on a date poll's days as they are made and changed, from
/// Supabase Realtime on `date_poll_votes`, which joins the
/// `supabase_realtime` publication in Chat piece 5 (the
/// `chat_card_events` migration). Realtime checks the table's select
/// policy for each change, so a phone hears only votes it may read.
///
/// The table has no `event_id`, so a listener names the days' own ids:
/// inserts and updates are heard for those days alone. A delete reaches
/// every listener with the row's key alone, and comes only from a day, an
/// event or an account going (Part A, 5A7): it is heard as "read again",
/// never counted.
///
/// As the event page's answers (`SupabaseAnswerChanges`): the stream
/// opens its own channel when listened to and removes it when let go,
/// fires each time the channel joins, and is quiet while it can't.
class SupabasePollVoteChanges {
  SupabasePollVoteChanges(this._client);

  final SupabaseClient _client;

  static const _table = 'date_poll_votes';

  /// Each channel's own topic, so two listeners never share one.
  static var _opened = 0;

  /// Votes on the days with [optionIds]. With none it is never heard.
  Stream<void> forDays(List<String> optionIds) {
    if (optionIds.isEmpty) return const Stream.empty();
    RealtimeChannel? channel;
    late final StreamController<void> changes;
    changes = StreamController<void>(
      onListen: () {
        void changed(PostgresChangePayload _) {
          if (!changes.isClosed) changes.add(null);
        }

        final onDays = PostgresChangeFilter(
          type: PostgresChangeFilterType.inFilter,
          column: 'option_id',
          value: optionIds,
        );
        final opened = _client.channel(
          '$_table:${optionIds.first}:${++_opened}',
        );
        for (final event in [
          PostgresChangeEvent.insert,
          PostgresChangeEvent.update,
        ]) {
          opened.onPostgresChanges(
            event: event,
            schema: 'public',
            table: _table,
            filter: onDays,
            callback: changed,
          );
        }
        opened.onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: _table,
          callback: changed,
        );
        channel = opened
          ..subscribe((status, _) {
            // Joined, or joined again: a vote may have landed meanwhile.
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
