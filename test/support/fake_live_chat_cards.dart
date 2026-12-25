import 'dart:async';

import 'package:rounds/features/chat_cards/chat_card_event.dart';
import 'package:rounds/features/chat_cards/chat_cards_failure.dart';
import 'package:rounds/features/chat_cards/chat_cards_repository.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import 'fake_crew_repository.dart';
import 'fake_events_repository.dart';

/// Chat piece 5's card read worked out from [events] as `chat_card_events`
/// does (Part A): one row for each event the caller reaches, in the order
/// asked, each once, with its counts and newest five faces for each
/// answer, the caller's own answer, and for a date poll its days with
/// their Can counts and the caller's votes. Counts leave out the people
/// in [blocked], as the caller's blocks do on the server. Its group's
/// members are the people [asked].
///
/// So answering on the card changes what the event page reads, and the
/// reverse. Changes are heard as the event page hears them
/// (`FakeEventsRepository.announce`).
class FakeLiveChatCards implements ChatCardsRepository {
  FakeLiveChatCards({
    required this.events,
    required this.crew,
    required this.caller,
  });

  final FakeEventsRepository events;
  final FakeCrewRepository crew;
  final String? Function() caller;

  /// The people the caller blocked.
  final blocked = <String>{};

  /// Every read, in order.
  final reads = <List<String>>[];

  /// When set, each read fails with it.
  Exception? failure;

  /// While set, each read waits for it, and then answers as things were
  /// when it was asked.
  Completer<void>? hold;

  @override
  Future<List<ChatCardEvent>> cardEvents(List<String> eventIds) async {
    reads.add(List.unmodifiable(eventIds));
    final fail = failure;
    if (fail != null) throw ChatCardsFailure(fail);
    final me = caller();
    if (me == null) return const [];
    final rows = [
      for (final id in {...eventIds}) ?_row(id, me),
    ];
    if (hold case final held?) await held.future;
    return rows;
  }

  ChatCardEvent? _row(String id, String me) {
    final detail = events.detailOf(id);
    if (detail == null || !events.reaches(me, detail.event)) return null;
    final event = detail.event;
    final audience = _audience(event)..removeAll(blocked);
    final answers = [
      for (final entry in detail.answers.entries)
        if (audience.contains(entry.key)) entry,
    ];
    final poll = detail.poll;
    final state = event.isCancelled
        ? ChatCardState.cancelled
        : event.isPolling
        ? ChatCardState.polling
        : ChatCardState.open;
    final voters = <String>{
      for (final day in poll?.votes.values ?? const <Map<String, bool>>[])
        for (final id in day.keys)
          if (audience.contains(id)) id,
    };
    return ChatCardEvent(
      eventId: id,
      hostId: event.creatorId,
      title: event.title,
      state: state,
      start: event.start,
      placeName: event.placeName,
      address: event.address,
      counts: {
        for (final response in RsvpResponse.values)
          response: answers.where((each) => each.value == response).length,
      },
      faces: {
        for (final response in RsvpResponse.values)
          response: [
            for (final each in answers.reversed)
              if (each.value == response) each.key,
          ].take(5).toList(),
      },
      myAnswer: detail.answers[me],
      answered: state == ChatCardState.polling ? voters.length : answers.length,
      asked: audience.length,
      days: state != ChatCardState.polling || poll == null
          ? null
          : [
              for (final option in poll.options)
                ChatCardDay(
                  optionId: option.id,
                  start: option.start,
                  can: [
                    for (final vote in (poll.votes[option.id] ?? {}).entries)
                      if (vote.value && audience.contains(vote.key)) vote.key,
                  ].length,
                  mine: poll.votes[option.id]?[me],
                ),
            ],
    );
  }

  /// Who the event reaches: its group's members, or a one-off's host and
  /// claimed guests.
  Set<String> _audience(Event event) {
    final groupId = event.groupId;
    if (groupId != null) return {...crew.membersOf(groupId)};
    return {event.creatorId, ...?events.oneOffGuests[event.id]};
  }

  @override
  Stream<void> changes(String eventId, {List<String> optionIds = const []}) =>
      events.answerChanges(eventId);
}
