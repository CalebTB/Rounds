import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../poll/supabase_poll_vote_changes.dart';
import 'chat_card_event.dart';
import 'chat_cards_failure.dart';
import 'chat_cards_repository.dart';
import 'supabase_chat_card_changes.dart';

/// The chat's cards from Supabase: the server function
/// `chat_card_events` (Chat piece 5, Part A), and their changes from
/// Realtime on `rsvps`, `event_messages` and `date_poll_votes`.
class SupabaseChatCardsRepository implements ChatCardsRepository {
  SupabaseChatCardsRepository(this._client)
    : _events = SupabaseChatCardChanges(_client),
      _votes = SupabasePollVoteChanges(_client);

  final SupabaseClient _client;
  final SupabaseChatCardChanges _events;
  final SupabasePollVoteChanges _votes;

  @override
  Future<List<ChatCardEvent>> cardEvents(List<String> eventIds) async {
    if (eventIds.isEmpty) return const [];
    try {
      final rows = await _client.rpc<List<dynamic>>(
        'chat_card_events',
        params: {'event_ids': eventIds},
      );
      return [
        for (final row in rows)
          ChatCardEvent.fromRow(row as Map<String, dynamic>),
      ];
    } on PostgrestException catch (error) {
      throw ChatCardsFailure(error);
    } on FormatException catch (error) {
      throw ChatCardsFailure(error);
    } on TypeError catch (error) {
      throw ChatCardsFailure(error);
    } on Exception catch (error) {
      // Out of reach: a dropped connection, a timeout.
      throw ChatCardsFailure(error);
    }
  }

  /// Each source's first signal says only that its channel joined, and is
  /// left out: the card has just been read with its messages, or was kept.
  /// Those after it are changes, or the channel joining again.
  @override
  Stream<void> changes(String eventId, {List<String> optionIds = const []}) {
    final sources = [
      _events.forEvent(eventId).skip(1),
      _votes.forDays(optionIds).skip(1),
    ];
    final heard = <StreamSubscription<void>>[];
    late final StreamController<void> out;
    out = StreamController<void>(
      onListen: () {
        for (final source in sources) {
          heard.add(source.listen((_) => out.add(null)));
        }
      },
      onCancel: () async {
        for (final each in heard) {
          await each.cancel();
        }
        heard.clear();
      },
    );
    return out.stream;
  }
}
