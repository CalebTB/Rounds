import 'dart:async';

import 'package:rounds/features/one_offs/event_person.dart';
import 'package:rounds/features/one_offs/one_off.dart';
import 'package:rounds/features/one_offs/one_offs_failure.dart';
import 'package:rounds/features/one_offs/one_offs_repository.dart';

/// The caller's one-offs and the people on each event, in memory (Sprint
/// 17). A test puts them in [oneOffs], by person, and [people], by event.
/// Each link is `ABCD2345` until it is replaced. Mutes and leaves are kept
/// for the tests to check; a leave takes the one-off out of the person's
/// list.
class FakeOneOffsRepository implements OneOffsRepository {
  FakeOneOffsRepository({required this.caller});

  final String? Function() caller;

  /// By person.
  final oneOffs = <String, List<OneOff>>{};

  /// By event.
  final people = <String, List<EventPerson>>{};

  /// The live link code, by event.
  final links = <String, String>{};

  /// The guest rows a link's browser holds: by `code:token`, the event.
  final claimable = <String, String>{};

  /// The guests removed, by their row's id.
  final removed = <String>[];

  /// The guest claims sent, as `code:token`.
  final claims = <String>[];

  /// Each Make it a round sent.
  final rounds = <({String eventId, String groupName})>[];

  /// Makes the group for a Make it a round, and returns its id: the test
  /// wires it to its crew. Without one, the group is `round-group`.
  String Function(String eventId, String groupName)? makeGroup;

  /// What `eventPeople` throws, apart from [failure].
  Object? peopleFailure;

  /// Holds `eventLink` alone until it completes.
  Completer<void>? linkHold;

  Object? removeFailure;
  Object? claimFailure;
  Object? roundFailure;

  final mutes = <({String eventId, bool muted})>[];
  final left = <String>[];
  final linksAsked = <String>[];

  Object? failure;
  Object? leaveFailure;
  Object? muteFailure;
  Completer<void>? hold;

  @override
  Future<List<OneOff>> myOneOffs() async {
    await hold?.future;
    _check(failure);
    return [...?oneOffs[_me()]]..sort((a, b) => a.title.compareTo(b.title));
  }

  @override
  Future<String> eventLink(String eventId) async {
    linksAsked.add(eventId);
    await hold?.future;
    await linkHold?.future;
    _check(failure);
    return links[eventId] ??= 'ABCD2345';
  }

  @override
  Future<String> replaceEventLink(String eventId) async {
    await hold?.future;
    _check(failure);
    return links[eventId] = 'WXYZ6789';
  }

  @override
  Future<void> setMuted(String eventId, bool muted) async {
    mutes.add((eventId: eventId, muted: muted));
    await hold?.future;
    _check(muteFailure);
    final mine = oneOffs[_me()];
    if (mine == null) return;
    oneOffs[_me()] = [
      for (final one in mine)
        one.eventId == eventId ? one.withMuted(muted) : one,
    ];
  }

  @override
  Future<void> leave(String eventId) async {
    await hold?.future;
    _check(leaveFailure);
    left.add(eventId);
    oneOffs[_me()]?.removeWhere((one) => one.eventId == eventId);
  }

  @override
  Future<List<EventPerson>> eventPeople(String eventId) async {
    await hold?.future;
    _check(failure);
    _check(peopleFailure);
    final found = people[eventId];
    if (found == null) throw const OneOffsFailure(OneOffsProblem.notFound);
    return found;
  }

  @override
  Future<void> removeGuest(String guestId) async {
    await hold?.future;
    _check(removeFailure);
    removed.add(guestId);
    for (final list in people.values) {
      list.removeWhere((person) => person.guestId == guestId);
    }
  }

  @override
  Future<String> claimGuest({
    required String code,
    required String token,
  }) async {
    claims.add('$code:$token');
    await hold?.future;
    _check(claimFailure);
    final eventId = claimable['$code:$token'];
    if (eventId == null) {
      throw const OneOffsFailure(OneOffsProblem.guestNotFound);
    }
    return eventId;
  }

  @override
  Future<String?> eventOfLink(String code) async {
    await hold?.future;
    _check(failure);
    for (final entry in links.entries) {
      if (entry.value == code) return entry.key;
    }
    return null;
  }

  @override
  Future<String> makeRound({
    required String eventId,
    required String groupName,
  }) async {
    rounds.add((eventId: eventId, groupName: groupName));
    await hold?.future;
    _check(roundFailure);
    oneOffs[_me()]?.removeWhere((one) => one.eventId == eventId);
    return makeGroup?.call(eventId, groupName) ?? 'round-group';
  }

  String _me() {
    final me = caller();
    if (me == null) throw const OneOffsFailure(OneOffsProblem.notFound);
    return me;
  }

  static void _check(Object? failure) {
    if (failure != null) throw failure;
  }
}
