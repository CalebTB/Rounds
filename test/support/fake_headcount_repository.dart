import 'dart:async';

import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/headcount/headcount.dart';
import 'package:rounds/features/headcount/headcount_failure.dart';
import 'package:rounds/features/headcount/headcount_repository.dart';

import 'fake_chat_repository.dart';
import 'fake_events_repository.dart';

/// The crew chat's headcounts on fakes (Chat piece 2, Part D), as Part A's
/// server functions keep them: a headcount's card is a message in the
/// fake [chat]'s crew chat, and making it an event makes the event in the
/// fake [events], marks the In people Going, closes it, and puts the grey
/// line and the event's card in the chat, as `headcount_to_event` does.
class FakeHeadcountRepository implements HeadcountRepository {
  FakeHeadcountRepository({
    required this.chat,
    required this.events,
    required String? Function() caller,
    required DateTime Function() now,
  }) : _caller = caller,
       _now = now;

  final FakeChatRepository chat;
  final FakeEventsRepository events;
  final String? Function() _caller;
  final DateTime Function() _now;

  String get _me => _caller() ?? testPeople.first.id;

  final _headcounts = <String, Headcount>{};
  final _heard = StreamController<String?>.broadcast();
  var _made = 0;

  /// Every call, in order.
  final asks = <({String groupId, String question, CalendarDay? day})>[];
  final answers = <({String headcountId, HeadcountAnswer? answer})>[];
  final closes = <String>[];
  final toEvents = <({String headcountId, EventDraft draft, String eventId})>[];

  /// Every headcount read.
  int reads = 0;

  /// When set, each write but [toEvent] fails with it.
  HeadcountFailure? failure;

  /// When set, each read fails with it.
  HeadcountFailure? readFailure;

  /// When set, [toEvent] waits for it before answering.
  Completer<void>? hold;

  /// The groups heard live now.
  final listening = <String>[];

  /// The headcount with [id] as stored.
  Headcount? headcountWith(String id) => _headcounts[id];

  /// Puts [asker]'s headcount in [groupId]'s crew chat at [sentAt], with
  /// [answered] answers. Returns its card's message.
  ChatMessage add({
    required String groupId,
    required String askerId,
    required String question,
    required DateTime sentAt,
    String? id,
    CalendarDay? day,
    Map<String, HeadcountAnswer> answered = const {},
    DateTime? closedAt,
    String? eventId,
  }) {
    final headcountId = id ?? 'headcount-${++_made}';
    final message = chat.addMessage(
      ChatMessage(
        id: 'card-$headcountId',
        room: ChatRoom.group(groupId),
        authorId: askerId,
        kind: ChatMessageKind.headcount,
        body: '',
        clientId: 'card-client-$headcountId',
        sentAt: sentAt.toUtc(),
        card: ChatHeadcountCard(headcountId),
      ),
    );
    _headcounts[headcountId] = Headcount(
      id: headcountId,
      messageId: message.id,
      groupId: groupId,
      askerId: askerId,
      question: question,
      day: day,
      closedAt: closedAt,
      eventId: eventId,
      answers: Map.unmodifiable(answered),
    );
    return message;
  }

  /// [personId]'s answer arrives, as from a friend's phone, and is heard
  /// live.
  void answerAs(String headcountId, String personId, HeadcountAnswer? answer) {
    final was = _headcounts[headcountId]!;
    _headcounts[headcountId] = was.withAnswer(personId, answer);
    announce(was.groupId);
  }

  /// Someone on another phone made it the event [eventId] first, so a
  /// second Make it an event is refused (RD065). Not heard live.
  void madeElsewhere(String headcountId, String eventId) {
    final was = _headcounts[headcountId]!;
    _headcounts[headcountId] = Headcount(
      id: was.id,
      messageId: was.messageId,
      groupId: was.groupId,
      askerId: was.askerId,
      question: was.question,
      day: was.day,
      closedAt: _now(),
      eventId: eventId,
      answers: was.answers,
    );
  }

  /// Fires [changes] for [groupId], as Realtime does.
  void announce(String groupId) => _heard.add(groupId);

  @override
  Future<ChatMessage> ask({
    required String groupId,
    required String clientId,
    required String question,
    CalendarDay? day,
  }) async {
    asks.add((groupId: groupId, question: question, day: day));
    final failed = failure;
    if (failed != null) throw failed;
    final message = add(
      groupId: groupId,
      askerId: _me,
      question: question.trim(),
      sentAt: _now(),
      day: day,
    );
    chat.announce(message.room.storageKey);
    return message;
  }

  @override
  Future<Headcount> headcount(String headcountId) async {
    reads++;
    final failed = readFailure;
    if (failed != null) throw failed;
    final found = _headcounts[headcountId];
    if (found == null) throw const HeadcountFailure(HeadcountProblem.notFound);
    return found;
  }

  @override
  Future<void> answer(String headcountId, HeadcountAnswer? answer) async {
    answers.add((headcountId: headcountId, answer: answer));
    final failed = failure;
    if (failed != null) throw failed;
    final was = _stored(headcountId);
    if (was.isClosed) throw const HeadcountFailure(HeadcountProblem.closed);
    _headcounts[headcountId] = was.withAnswer(_me, answer);
  }

  @override
  Future<void> close(String headcountId) async {
    closes.add(headcountId);
    final failed = failure;
    if (failed != null) throw failed;
    final was = _stored(headcountId);
    if (was.askerId != _me) {
      throw const HeadcountFailure(HeadcountProblem.notAsker);
    }
    if (!was.isClosed) _headcounts[headcountId] = was.closed(_now());
    announce(was.groupId);
  }

  @override
  Future<String> toEvent(
    String headcountId,
    EventDraft draft, {
    required PhoneTimeZone zone,
    String? zoneName,
    required String eventId,
    String? circleId,
    bool guestsOn = false,
  }) async {
    toEvents.add((headcountId: headcountId, draft: draft, eventId: eventId));
    await hold?.future;
    final was = _headcounts[headcountId];
    if (was == null) throw const EventsFailure(EventsProblem.notFound);
    if (was.eventId != null) {
      if (was.eventId == eventId) return eventId;
      throw const EventsFailure(EventsProblem.alreadyAnEvent);
    }
    if (was.closedAt != null) {
      throw const EventsFailure(EventsProblem.headcountClosed);
    }
    final saidIn = was.idsOf(HeadcountAnswer.yes);
    if (saidIn.isEmpty) throw const EventsFailure(EventsProblem.nobodyIn);
    // Not through the phone's create: headcount_to_event makes it.
    final made = events.addEvent(
      id: eventId,
      groupId: was.groupId,
      creatorId: _me,
      title: draft.title,
      start: draft.startIn(zone),
      note: draft.note,
      placeName: draft.placeName,
      address: draft.address,
      secretSanta: draft.secretSanta,
      bringListOn: draft.bringList,
      repeat: draft.repeat,
      timeZone: zoneName ?? 'UTC',
      dayZone: zone,
      circleId: circleId,
      guestsOn: guestsOn,
    );
    for (final personId in saidIn) {
      events.putAnswer(made, personId, RsvpResponse.going);
    }
    _headcounts[headcountId] = Headcount(
      id: was.id,
      messageId: was.messageId,
      groupId: was.groupId,
      askerId: was.askerId,
      question: was.question,
      day: was.day,
      closedAt: _now(),
      eventId: made,
      answers: was.answers,
    );
    // A circle's event puts nothing in the crew chat (Part A, A17).
    if (circleId == null) {
      final room = ChatRoom.group(was.groupId);
      chat
        ..addLine(
          room.storageKey,
          ChatLineMadeEvent(
            actorId: _me,
            actorName: testPeople.firstWhere((p) => p.id == _me).firstName,
            title: draft.title.trim(),
            eventId: made,
            headcountId: headcountId,
          ),
        )
        ..addMessage(
          ChatMessage(
            id: 'event-card-$made',
            room: room,
            authorId: _me,
            kind: ChatMessageKind.event,
            body: '',
            clientId: 'event-card-client-$made',
            sentAt: _now(),
            card: ChatEventCard(eventId: made, headcountId: headcountId),
          ),
        )
        ..announce(room.storageKey);
    }
    announce(was.groupId);
    return made;
  }

  @override
  Stream<void> changes(String groupId) {
    StreamSubscription<String?>? heard;
    late final StreamController<void> out;
    out = StreamController<void>(
      onListen: () {
        listening.add(groupId);
        heard = _heard.stream
            .where((id) => id == null || id == groupId)
            .listen((_) => out.add(null));
      },
      onCancel: () async {
        listening.remove(groupId);
        await heard?.cancel();
      },
    );
    return out.stream;
  }

  Headcount _stored(String id) =>
      _headcounts[id] ??
      (throw const HeadcountFailure(HeadcountProblem.notFound));
}
