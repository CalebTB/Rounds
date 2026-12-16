import '../events/rsvp_response.dart';
import 'chat_card_event.dart';

/// A card as it shows the moment you tap, before the server says so
/// (Motion 5: "It moves the moment you tap and saves behind it"). The
/// next read replaces it with what the server holds.
extension ChatCardEdits on ChatCardEvent {
  /// [personId]'s answer moved to [answer]: its count and faces gain them,
  /// and the answer they had loses them.
  ChatCardEvent withAnswer(String personId, RsvpResponse answer) {
    final was = myAnswer;
    if (was == answer) return this;
    final shownFaces = {
      for (final response in RsvpResponse.values)
        response: [
          if (response == answer) personId,
          for (final id in faces[response] ?? const <String>[])
            if (id != personId) id,
        ].take(_facesKept).toList(),
    };
    return _copy(
      counts: {
        for (final response in RsvpResponse.values)
          response:
              (counts[response] ?? 0) +
              (response == answer ? 1 : 0) -
              (response == was ? 1 : 0),
      },
      faces: shownFaces,
      myAnswer: answer,
      answered: was == null ? answered + 1 : answered,
    );
  }

  /// The reader's vote on the day [optionId] set to [available]: true
  /// Can, false Can't.
  ChatCardEvent withVote(String optionId, {required bool available}) {
    final shown = days;
    if (shown == null) return this;
    final votedBefore = shown.any((day) => day.mine != null);
    final next = [
      for (final day in shown)
        if (day.optionId != optionId)
          day
        else
          ChatCardDay(
            optionId: day.optionId,
            start: day.start,
            can: day.can + (available ? 1 : 0) - (day.mine ?? false ? 1 : 0),
            mine: available,
          ),
    ];
    return _copy(days: next, answered: votedBefore ? answered : answered + 1);
  }

  ChatCardEvent _copy({
    Map<RsvpResponse, int>? counts,
    Map<RsvpResponse, List<String>>? faces,
    RsvpResponse? myAnswer,
    int? answered,
    List<ChatCardDay>? days,
  }) => ChatCardEvent(
    eventId: eventId,
    hostId: hostId,
    title: title,
    state: state,
    start: start,
    placeName: placeName,
    address: address,
    counts: counts ?? this.counts,
    faces: faces ?? this.faces,
    myAnswer: myAnswer ?? this.myAnswer,
    answered: answered ?? this.answered,
    asked: asked,
    days: days ?? this.days,
  );
}

/// The most faces the server sends for each answer (`chat_card_events`).
const _facesKept = 5;
