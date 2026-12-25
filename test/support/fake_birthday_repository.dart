import 'dart:async';

import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/birthday_repository.dart';

import 'fake_limits_repository.dart';
import 'fake_time_zone.dart';

/// The boards' people (V2BdayCrew): The Usuals, eight of them. Caleb is
/// "You" on the friends' boards; Priya's birthday is Tuesday, Dec 15, 2026.
/// Sam, Jordan and Alex are the test people of those names.
abstract final class BdayPeople {
  static const sam = '00000000-0000-4000-8000-000000000001';
  static const jordan = '00000000-0000-4000-8000-000000000002';
  static const alex = '00000000-0000-4000-8000-000000000003';
  static const priya = 'b1a0c0de-0000-4000-8000-00000000b001';
  static const caleb = 'b1a0c0de-0000-4000-8000-00000000b002';
  static const dana = 'b1a0c0de-0000-4000-8000-00000000b003';
  static const marcus = 'b1a0c0de-0000-4000-8000-00000000b004';
  static const tess = 'b1a0c0de-0000-4000-8000-00000000b005';

  static const theUsuals = 'b1a0c0de-0000-4000-8000-00000000b0a1';
  static const priyaPlan = 'b1a0c0de-0000-4000-8000-00000000b0b1';

  static const names = {
    sam: 'Sam',
    jordan: 'Jordan',
    alex: 'Alex',
    priya: 'Priya',
    caleb: 'Caleb',
    dana: 'Dana',
    marcus: 'Marcus',
    tess: 'Tess',
  };
}

/// Priya's birthday, Tuesday, Dec 15, 2026, in Central time.
const priyaBirthday = CalendarDay(2026, 12, 15);

/// Midnight Central on [day].
DateTime centralMidnight(CalendarDay day) => FakeTimeZone.central.momentAt(day);

/// Priya's plan as the boards draw it before Caleb signs (V2BdayPlan,
/// V2BdayCard): opened Dec 1, four of seven signed.
BirthdayPlan priyaPlan({
  int signedCount = 4,
  bool youSigned = false,
  String? yourNote,
  DateTime? sentAt,
  DateTime? openedAt,
}) => BirthdayPlan(
  id: BdayPeople.priyaPlan,
  groupId: BdayPeople.theUsuals,
  personId: BdayPeople.priya,
  personName: 'Priya',
  birthday: priyaBirthday,
  opensAt: centralMidnight(const CalendarDay(2026, 12, 1)),
  sendsAt: centralMidnight(priyaBirthday),
  closesAt: centralMidnight(const CalendarDay(2026, 12, 22)),
  signedCount: signedCount,
  groupSize: 7,
  youSigned: youSigned,
  yourNote: yourNote,
  sentAt: sentAt,
  openedAt: openedAt,
);

BirthdayNote _note(String author, String words, int dayOfDec, int hour) =>
    BirthdayNote(
      authorId: author,
      authorName: BdayPeople.names[author]!,
      words: words,
      writtenAt: centralMidnight(
        CalendarDay(2026, 12, dayOfDec),
      ).add(Duration(hours: hour)),
    );

/// The notes before Caleb signs, oldest first (V2BdayCard).
final priyaNotesSoFar = [
  _note(BdayPeople.jordan, 'Happy birthday, P. Cake’s on us.', 1, 9),
  _note(BdayPeople.sam, 'Another lap around the sun!', 1, 12),
  _note(BdayPeople.dana, 'Have the best day.', 2, 18),
  _note(BdayPeople.marcus, 'To the best trivia partner.', 3, 20),
];

/// Every note on the card as it went out, oldest first (V2BdayCardOpen).
final priyaCardNotes = [
  _note(BdayPeople.jordan, 'Happy birthday, P. Cake’s on us.', 1, 9),
  _note(BdayPeople.sam, 'Another lap around the sun!', 1, 12),
  _note(BdayPeople.dana, 'Have the best day.', 2, 18),
  _note(BdayPeople.alex, 'HBD! See you Saturday.', 4, 10),
  _note(BdayPeople.caleb, 'Happy birthday! Next round’s on me.', 5, 21),
  _note(BdayPeople.marcus, 'To the best trivia partner.', 7, 8),
  _note(BdayPeople.tess, 'So glad you’re in this crew.', 14, 22),
];

/// Priya's card from The Usuals, sent at midnight on the day, not yet
/// opened (V2BdayEnvelope, V2BdayHomeDay).
BirthdayCard priyaCard({DateTime? openedAt}) => BirthdayCard(
  planId: BdayPeople.priyaPlan,
  groupId: BdayPeople.theUsuals,
  groupName: 'The Usuals',
  birthday: priyaBirthday,
  notes: priyaCardNotes,
  openedAt: openedAt,
);

/// Birthday plans, notes and cards on fakes (bday-1, Part G), for every
/// part's tests. Empty by default; [FakeBirthdayRepository.priya] holds
/// the boards' case. What Home shows ([home]) and the cards each person
/// has ([cards]) are set by the test, not worked out from the clock:
/// Part A's server does that.
class FakeBirthdayRepository implements BirthdayRepository {
  FakeBirthdayRepository({
    String? Function()? caller,
    DateTime Function()? now,
    this.noteMaxLength = fakeBirthdayNoteMaxLength,
  }) : _caller = caller ?? (() => BdayPeople.caleb),
       _now = now ?? DateTime.now;

  /// The boards' case: Priya's plan open in The Usuals, four signed, its
  /// heads-up on Home; and, for Priya, her card from The Usuals today.
  factory FakeBirthdayRepository.priya({
    String? Function()? caller,
    DateTime Function()? now,
  }) {
    final fake = FakeBirthdayRepository(caller: caller, now: now);
    fake.plans[BdayPeople.priyaPlan] = priyaPlan();
    fake.notesOf[BdayPeople.priyaPlan] = [...priyaNotesSoFar];
    fake.home[BdayPeople.theUsuals] = [HeadsUp(priyaPlan())];
    fake.cards[BdayPeople.priya] = [priyaCard()];
    fake.today[BdayPeople.priya] = [priyaCard()];
    return fake;
  }

  final String? Function() _caller;
  final DateTime Function() _now;
  final int noteMaxLength;

  String get _me => _caller() ?? BdayPeople.caleb;

  /// Every plan, by its id, as the signed-in friend sees it.
  final plans = <String, BirthdayPlan>{};

  /// Each plan's notes, oldest first.
  final notesOf = <String, List<BirthdayNote>>{};

  /// What Home shows in each group.
  final home = <String, List<HomeBirthday>>{};

  /// Each person's cards, newest first, and those sent today.
  final cards = <String, List<BirthdayCard>>{};
  final today = <String, List<BirthdayCard>>{};

  /// Every call, in order.
  final signs = <({String planId, String words})>[];
  final opened = <String>[];

  /// Every read.
  int reads = 0;

  /// When set, each write fails with it.
  BirthdayFailure? failure;

  /// When set, each read fails with it.
  BirthdayFailure? readFailure;

  /// When set, [sign] waits for it before answering.
  Completer<void>? hold;

  Future<void> _read() async {
    reads++;
    final problem = readFailure;
    if (problem != null) throw problem;
  }

  @override
  Future<List<BirthdayPlan>> openPlans(String groupId) async {
    await _read();
    final now = _now();
    return [
      for (final plan in plans.values)
        if (plan.groupId == groupId &&
            plan.personId != _me &&
            now.isBefore(plan.closesAt))
          plan,
    ]..sort((a, b) => a.sendsAt.compareTo(b.sendsAt));
  }

  @override
  Future<BirthdayPlan> plan(String planId) async {
    await _read();
    final plan = plans[planId];
    if (plan == null || plan.personId == _me) {
      throw const BirthdayFailure(BirthdayProblem.notFound);
    }
    return plan;
  }

  @override
  Future<List<BirthdayNote>> notes(String planId) async {
    await _read();
    final plan = plans[planId];
    if (plan == null || plan.personId == _me) {
      throw const BirthdayFailure(BirthdayProblem.notFound);
    }
    return [...?notesOf[planId]];
  }

  @override
  Future<void> sign(String planId, String words) async {
    signs.add((planId: planId, words: words));
    await hold?.future;
    final problem = failure;
    if (problem != null) throw problem;
    final plan = plans[planId];
    if (plan == null || plan.personId == _me) {
      throw const BirthdayFailure(BirthdayProblem.notFound);
    }
    final trimmed = words.trim();
    if (trimmed.isEmpty || trimmed.runes.length > noteMaxLength) {
      throw const BirthdayFailure(BirthdayProblem.refused);
    }
    // Once the card is out only a first, late note goes in (Builds 3).
    if (!_now().isBefore(plan.sendsAt) && plan.youSigned) {
      throw const BirthdayFailure(BirthdayProblem.sent);
    }
    final notes = notesOf.putIfAbsent(planId, () => []);
    final at = notes.indexWhere((note) => note.authorId == _me);
    final note = BirthdayNote(
      authorId: _me,
      authorName: BdayPeople.names[_me] ?? 'You',
      words: trimmed,
      writtenAt: at < 0 ? _now() : notes[at].writtenAt,
    );
    if (at < 0) {
      notes.add(note);
    } else {
      notes[at] = note;
    }
    plans[planId] = BirthdayPlan(
      id: plan.id,
      groupId: plan.groupId,
      personId: plan.personId,
      personName: plan.personName,
      birthday: plan.birthday,
      opensAt: plan.opensAt,
      sendsAt: plan.sendsAt,
      closesAt: plan.closesAt,
      sentAt: plan.sentAt,
      openedAt: plan.openedAt,
      signedCount: plan.signedCount + (plan.youSigned ? 0 : 1),
      groupSize: plan.groupSize,
      youSigned: true,
      yourNote: trimmed,
    );
  }

  @override
  Future<List<HomeBirthday>> homeBirthdays(String groupId) async {
    await _read();
    return [...?home[groupId]];
  }

  @override
  Future<List<BirthdayCard>> myCards() async {
    await _read();
    return [...?cards[_me]];
  }

  @override
  Future<List<BirthdayCard>> cardsToday() async {
    await _read();
    return [...?today[_me]];
  }

  @override
  Future<void> markOpened(String planId) async {
    opened.add(planId);
    final problem = failure;
    if (problem != null) throw problem;
  }
}
