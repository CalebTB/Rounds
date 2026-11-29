import 'dart:async';

import 'package:rounds/features/santa/data/santa_failure.dart';
import 'package:rounds/features/santa/data/santa_repository.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';
import 'package:rounds/features/santa/models/santa_detail.dart';
import 'package:rounds/features/santa/models/santa_match.dart';
import 'package:rounds/features/santa/models/santa_pair.dart';
import 'package:rounds/features/santa/models/wish_list.dart';

/// One event's Secret Santa in memory, following the server's rules: only
/// [members] read it, each answers for themselves until the draw, only
/// [hostId] reads the pairs and sets up and draws, before the draw, and
/// after it each giver reads only their own match and that person's list.
///
/// The draw gives each person in to the next one in, in the order they
/// answered, unless [drawFailure] is set; it is refused with too few in.
///
/// Each `…Failure` makes that call fail with it. While [hold] is set every
/// call waits on it first; while [answerHold] is set only answers do.
class FakeSantaRepository implements SantaRepository {
  FakeSantaRepository({
    required this.caller,
    required this.eventId,
    required this.groupId,
    required this.hostId,
    required this.members,
    this.minPeople = 3,
  });

  final String? Function() caller;
  final String eventId;
  final String groupId;
  final String hostId;
  final List<String> members;
  final int minPeople;

  /// First names by id, as the caller can read them: someone who left
  /// has none.
  final names = <String, String>{};

  bool on = true;
  int? budgetCents;
  DateTime? drawnAt;
  final answers = <String, SantaAnswer>{};
  final pairs = <SantaPair>{};
  final wishes = <String, WishList>{};
  final matches = <String, String>{};

  SantaFailure? loadFailure;
  SantaFailure? answerFailure;
  SantaFailure? wishFailure;
  SantaFailure? setupFailure;
  SantaFailure? drawFailure;
  Completer<void>? hold;
  Completer<void>? answerHold;

  /// What was asked, in order.
  final loads = <String>[];
  final answered = <({String personId, SantaAnswer answer})>[];
  final wishesSaved = <WishList>[];
  final limitsSet = <int?>[];
  final pairsAdded = <SantaPair>[];
  final pairsRemoved = <SantaPair>[];
  int draws = 0;

  @override
  Future<SantaDetail> load(String eventId, {required String personId}) async {
    loads.add(eventId);
    await hold?.future;
    if (loadFailure case final failure?) throw failure;
    _member(eventId);
    if (!on) throw const SantaFailure(SantaProblem.off);
    final receiver = matches[personId];
    return SantaDetail(
      eventId: eventId,
      groupId: groupId,
      hostId: hostId,
      personId: personId,
      members: members,
      answers: {
        for (final entry in answers.entries)
          if (members.contains(entry.key)) entry.key: entry.value,
      },
      budgetCents: budgetCents,
      drawnAt: drawnAt,
      pairs: personId == hostId ? [...pairs] : const [],
      myWish: wishes[personId] ?? WishList.empty,
      match: receiver == null
          ? null
          : SantaMatch(
              receiverId: receiver,
              name: names[receiver],
              wish: wishes[receiver] ?? WishList.empty,
            ),
    );
  }

  @override
  Future<void> answer(
    String eventId, {
    required String personId,
    required SantaAnswer answer,
  }) async {
    answered.add((personId: personId, answer: answer));
    await hold?.future;
    await answerHold?.future;
    if (answerFailure case final failure?) throw failure;
    _member(eventId);
    if (personId != caller()) throw const SantaFailure(SantaProblem.refused);
    if (drawnAt != null) throw const SantaFailure(SantaProblem.alreadyDrawn);
    answers
      ..remove(personId)
      ..[personId] = answer;
  }

  @override
  Future<void> saveWish(
    String eventId, {
    required String personId,
    required WishList wish,
  }) async {
    wishesSaved.add(wish);
    await hold?.future;
    if (wishFailure case final failure?) throw failure;
    _member(eventId);
    if (personId != caller()) throw const SantaFailure(SantaProblem.refused);
    wishes[personId] = wish;
  }

  @override
  Future<void> setGiftLimit(String eventId, {required int? dollars}) async {
    limitsSet.add(dollars);
    await _setup(eventId);
    budgetCents = dollars == null ? null : dollars * 100;
  }

  @override
  Future<void> addPair(String eventId, SantaPair pair) async {
    pairsAdded.add(pair);
    await _setup(eventId);
    if (!members.contains(pair.a) || !members.contains(pair.b)) {
      throw const SantaFailure(SantaProblem.notInGroup);
    }
    pairs.add(pair);
  }

  @override
  Future<void> removePair(String eventId, SantaPair pair) async {
    pairsRemoved.add(pair);
    await _setup(eventId);
    pairs.remove(pair);
  }

  @override
  Future<void> draw(String eventId) async {
    draws++;
    await _setup(eventId, failure: drawFailure);
    final joined = [
      for (final entry in answers.entries)
        if (entry.value == SantaAnswer.joined && members.contains(entry.key))
          entry.key,
    ];
    if (joined.length < minPeople) {
      throw const SantaFailure(SantaProblem.tooFew);
    }
    for (final (i, giver) in joined.indexed) {
      matches[giver] = joined[(i + 1) % joined.length];
    }
    drawnAt = DateTime.utc(2026, 12, 10, 20);
  }

  /// The checks every host setup call makes first, in the server's order.
  Future<void> _setup(String eventId, {SantaFailure? failure}) async {
    await hold?.future;
    if (failure ?? setupFailure case final failure?) throw failure;
    if (eventId != this.eventId || caller() != hostId) {
      throw const SantaFailure(SantaProblem.notFound);
    }
    if (!members.contains(hostId)) {
      throw const SantaFailure(SantaProblem.notFound);
    }
    if (!on) throw const SantaFailure(SantaProblem.off);
    if (drawnAt != null) throw const SantaFailure(SantaProblem.alreadyDrawn);
  }

  void _member(String eventId) {
    final me = caller();
    if (eventId != this.eventId || me == null || !members.contains(me)) {
      throw const SantaFailure(SantaProblem.notFound);
    }
  }
}
