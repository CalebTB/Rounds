// Who hasn't on Friendsgiving as V2NudgeWho draws it, for the screen's
// tests and its board shots. The board's Priya is Morgan here and its Dana
// is Taylor, as the fakes have only the seven test people.
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/waiting/event_waiting.dart';
import 'package:rounds/features/waiting/waiting_person.dart';

import '../event/event_test_kit.dart' show noonInCentral;

final _sam = testPeople[0];
final _alex = testPeople[2];
final _morgan = testPeople[5];
final _taylor = testPeople[6];

/// Alex hasn't answered (asked 5 days ago), Morgan and Sam owe $16 each,
/// and Sam and Taylor bring nothing yet: 4 people.
///
/// With [nudgedAt], everyone on the lists was nudged then, and Nudge all
/// comes back 24 hours after it (V2NudgeSent).
EventWaiting friendsgivingWaiting({DateTime? nudgedAt}) {
  final nudged = nudgedAt?.toUtc();
  WaitingPerson person(TestPerson who, {DateTime? askedAt, int? amountCents}) =>
      WaitingPerson(
        id: who.id,
        name: who.firstName,
        askedAt: askedAt,
        nudgedAt: nudged,
        amountCents: amountCents,
      );
  return EventWaiting(
    answer: [
      person(
        _alex,
        askedAt: (nudged ?? noonInCentral.subtract(const Duration(days: 5)))
            .toUtc(),
      ),
    ],
    pay: [person(_morgan, amountCents: 1600), person(_sam, amountCents: 1600)],
    bring: [person(_sam), person(_taylor)],
    peopleCount: 4,
    nudgeAllBackAt: nudged?.add(const Duration(hours: 24)),
  );
}
