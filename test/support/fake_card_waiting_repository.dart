import 'package:rounds/core/clock/clock.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat_suggest/card_waiting.dart';
import 'package:rounds/features/chat_suggest/card_waiting_repository.dart';
import 'package:rounds/features/nudge/nudge_failure.dart';

/// nudges-1's `event_waiting` and `nudge_all` on a fake, answers only, as
/// Part A builds them, for Chat piece 6's card row until nudges-1 is in
/// `dev`.
///
/// Only the host reads or nudges: anyone else, or an event not in
/// [held], is notFound (RD007). Nudge sends to everyone in the
/// event's list and records each in [nudged], once a day per event
/// ([NudgeTiming.onceIn], RD016 with when it comes back), and with nobody
/// waiting it is nothingToNudge (RD017).
class FakeCardWaitingRepository implements CardWaitingRepository {
  FakeCardWaitingRepository(this._clock, {Map<String, CardWaiting>? held})
    : held = {...?held};

  final Clock _clock;

  /// What the server holds, by event id. A test changes it to stand for a
  /// friend's answer.
  final Map<String, CardWaiting> held;

  /// Every read, by event id, in order.
  final reads = <String>[];

  /// Every answer nudge sent, as (event id, person id), in order.
  final nudged = <(String, String)>[];

  /// When set, every call fails with it.
  NudgeFailure? failure;

  /// While set, a nudge waits for it before it answers.
  Future<void>? hold;

  @override
  Future<CardWaiting> waiting(String eventId) async {
    reads.add(eventId);
    final fail = failure;
    if (fail != null) throw fail;
    final found = held[eventId];
    if (found == null) throw const NudgeFailure(NudgeProblem.notFound);
    return found;
  }

  @override
  Future<DateTime?> nudgeAnswers(String eventId) async {
    await hold;
    final fail = failure;
    if (fail != null) throw fail;
    final found = held[eventId];
    if (found == null) throw const NudgeFailure(NudgeProblem.notFound);
    final now = _clock.now();
    final back = found.nudgeAllBackAt;
    if (back != null && back.isAfter(now)) throw NudgeAllTooSoon(back);
    if (found.people.isEmpty) {
      throw const NudgeFailure(NudgeProblem.nothingToNudge);
    }
    final backAt = now.add(NudgeTiming.onceIn);
    for (final person in found.people) {
      nudged.add((eventId, person.id));
    }
    held[eventId] = CardWaiting(
      people: [
        for (final person in found.people)
          CardWaitingPerson(id: person.id, name: person.name, nudgedAt: now),
      ],
      nudgeAllBackAt: backAt,
    );
    return backAt;
  }
}
