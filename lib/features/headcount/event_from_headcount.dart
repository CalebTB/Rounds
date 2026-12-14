import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/widgets/widgets.dart';
import '../events/events_failure.dart';

/// What Make it an event opens New event with (V2CreateFromHeadcount;
/// Chat piece 2, Builds 13): the question as the name, the day, the
/// headcount's group, and for the banner the In people and how many others
/// get the invite. Read once, when the form opens.
@immutable
class EventFromHeadcount {
  const EventFromHeadcount({
    required this.headcountId,
    required this.groupId,
    required this.question,
    required this.saidIn,
    required this.others,
    this.day,
  });

  final String headcountId;
  final String groupId;
  final String question;
  final CalendarDay? day;

  /// Everyone who said In, oldest answer first: they'll be marked Going.
  final List<AvatarPerson> saidIn;

  /// The group's other members the reader can see, who get the invite.
  final int others;

  @override
  bool operator ==(Object other) =>
      other is EventFromHeadcount &&
      other.headcountId == headcountId &&
      other.groupId == groupId &&
      other.question == question &&
      other.day == day &&
      listEquals(other.saidIn, saidIn) &&
      other.others == others;

  @override
  int get hashCode => Object.hash(
    headcountId,
    groupId,
    question,
    day,
    Object.hashAll(saidIn),
    others,
  );
}

/// How New event from a headcount closed, for the crew chat to say.
sealed class HeadcountEventOutcome {
  const HeadcountEventOutcome();
}

/// The event was made: "Lake day is made. 4 people are Going."
final class HeadcountEventMade extends HeadcountEventOutcome {
  const HeadcountEventMade({
    required this.eventId,
    required this.title,
    required this.going,
  });

  final String eventId;
  final String title;

  /// How many said In when it was sent.
  final int going;
}

/// It can't be made any more: already an event, closed, or nobody In.
final class HeadcountEventRefused extends HeadcountEventOutcome {
  const HeadcountEventRefused(this.problem);

  final EventsProblem problem;
}
