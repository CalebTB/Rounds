// Chat piece 5, Part B: a live card as it shows the moment you tap, before
// the server says so (Motion 5).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/chat_cards/chat_card_edits.dart';
import 'package:rounds/features/chat_cards/chat_card_event.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';

ChatCardEvent card({
  RsvpResponse? mine,
  Map<RsvpResponse, List<String>> faces = const {},
  List<ChatCardDay>? days,
  int answered = 2,
}) => ChatCardEvent(
  eventId: 'e1',
  hostId: 'host',
  title: 'Lake day',
  state: days == null ? ChatCardState.open : ChatCardState.polling,
  counts: {
    for (final response in RsvpResponse.values)
      response: faces[response]?.length ?? 0,
  },
  faces: faces,
  answered: answered,
  asked: 7,
  myAnswer: mine,
  days: days,
);

ChatCardDay day(String id, int can, {bool? mine}) => ChatCardDay(
  optionId: id,
  start: const StartsOn(CalendarDay(2026, 12, 19)),
  can: can,
  mine: mine,
);

void main() {
  test('a first answer adds a count and your face first, and one more '
      'answered', () {
    final now = card(
      faces: {
        RsvpResponse.going: ['a', 'b'],
      },
    ).withAnswer('me', RsvpResponse.going);
    expect(now.myAnswer, RsvpResponse.going);
    expect(now.counts[RsvpResponse.going], 3);
    expect(now.faces[RsvpResponse.going], ['me', 'a', 'b']);
    expect(now.answered, 3);
  });

  test('changing an answer moves the count and the face, and keeps how many '
      'answered', () {
    final now = card(
      mine: RsvpResponse.going,
      faces: {
        RsvpResponse.going: ['me', 'a'],
        RsvpResponse.maybe: ['b'],
      },
    ).withAnswer('me', RsvpResponse.maybe);
    expect(now.counts[RsvpResponse.going], 1);
    expect(now.counts[RsvpResponse.maybe], 2);
    expect(now.faces[RsvpResponse.going], ['a']);
    expect(now.faces[RsvpResponse.maybe], ['me', 'b']);
    expect(now.answered, 2);
  });

  test('faces stay at the five the server sends', () {
    final now = card(
      faces: {
        RsvpResponse.going: ['a', 'b', 'c', 'd', 'e'],
      },
    ).withAnswer('me', RsvpResponse.going);
    expect(now.faces[RsvpResponse.going], ['me', 'a', 'b', 'c', 'd']);
    expect(now.counts[RsvpResponse.going], 6);
  });

  test('the same answer again changes nothing', () {
    final was = card(mine: RsvpResponse.going);
    expect(identical(was.withAnswer('me', RsvpResponse.going), was), isTrue);
  });

  test('a first vote counts you answered once; Can and Can\'t move the '
      'day\'s count', () {
    final was = card(days: [day('d1', 1), day('d2', 2)], answered: 1);
    final first = was.withVote('d1', available: true);
    expect(first.days![0].can, 2);
    expect(first.days![0].mine, isTrue);
    expect(first.answered, 2);

    final second = first.withVote('d2', available: false);
    expect(second.days![1].can, 2);
    expect(second.days![1].mine, isFalse);
    expect(second.answered, 2);

    final changed = second.withVote('d1', available: false);
    expect(changed.days![0].can, 1);
    expect(changed.days![0].mine, isFalse);
  });

  test('a vote on an event with no days changes nothing', () {
    final was = card();
    expect(identical(was.withVote('d1', available: true), was), isTrue);
  });
}
