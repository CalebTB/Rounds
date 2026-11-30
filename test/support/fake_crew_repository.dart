import 'dart:async';

import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/clock.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/crew/crew_repository.dart';
import 'package:rounds/features/crew/group_invite.dart';

import 'fake_clock.dart';
import 'fake_profile_repository.dart';

/// A test person's name and birthday, as the crew sees them.
typedef FakePerson = ({String firstName, int birthMonth, int birthDay});

/// The seven test people, each with a birthday the tests can count on.
final Map<String, FakePerson> fakePeople = {
  for (var i = 0; i < testPeople.length; i++)
    testPeople[i].id: (
      firstName: testPeople[i].firstName,
      birthMonth: i + 1,
      birthDay: 10 + i,
    ),
};

/// An invite code in memory.
class FakeInvite {
  FakeInvite({
    required this.groupId,
    required this.expiresAt,
    this.revoked = false,
  });

  final String groupId;
  DateTime expiresAt;
  bool revoked;
}

/// The crew in memory, following the server's rules: one group per person,
/// an owner who starts it, a group name no longer than [groupNameMax], a
/// group only its members can read, codes read in any case with spaces and
/// hyphens ignored, an expired code refused, and a person in a group
/// getting their own group back for one of its own codes. Each fresh code
/// is one no invite has yet.
///
/// [caller] says who is signed in, as `auth.uid()` does on the server.
/// With [profiles], someone with no profile is refused and a saved first
/// name and birthday is used; otherwise names come from [people].
///
/// Each `…Failure` makes that call fail with it; [lookUpError] and
/// [groupError] make the reads fail. While [hold] is set, every call waits
/// on it first. [clock] is when the server thinks it is: `testToday` unless
/// given, and `pumpApp` gives its default crew the app's own clock.
class FakeCrewRepository implements CrewRepository {
  FakeCrewRepository({
    required this.caller,
    this.profiles,
    Map<String, FakePerson>? people,
    Clock? clock,
  }) : people = people ?? fakePeople,
       clock = clock ?? FakeClock(testToday);

  /// All seven test people in one group, "The Usuals", Sam its owner, in
  /// the seed's order.
  factory FakeCrewRepository.allInOneGroup({
    required String? Function() caller,
    FakeProfileRepository? profiles,
    Clock? clock,
  }) {
    final crew = FakeCrewRepository(
      caller: caller,
      profiles: profiles,
      clock: clock,
    );
    crew.addGroup(
      name: 'The Usuals',
      members: [for (final person in testPeople) person.id],
    );
    return crew;
  }

  final String? Function() caller;
  final FakeProfileRepository? profiles;
  final Map<String, FakePerson> people;
  final Clock clock;

  /// Now, as the server sees it.
  DateTime get now => clock.now();

  /// The longest group name the server takes, in code points, as
  /// `app_config`'s `group_name_max_length` (and `FakeLimitsRepository`).
  int groupNameMax = 40;

  CrewFailure? startFailure;
  CrewFailure? joinFailure;
  CrewFailure? inviteFailure;
  Object? lookUpError;
  Object? groupError;
  Completer<void>? hold;

  /// What was asked, in order.
  final started = <String>[];
  final joinedWith = <String>[];
  final invitesAsked = <String>[];
  int groupReads = 0;

  final _groups = <String, _FakeGroup>{};
  final invites = <String, FakeInvite>{};
  var _made = 0;

  /// Puts a group in place: the first of [members] owns it. Returns its id.
  String addGroup({required String name, required List<String> members}) {
    final id = 'group-${++_made}';
    _groups[id] = _FakeGroup(name: name, ownerId: members.first)
      ..members.addAll(members);
    return id;
  }

  /// Puts an invite in place for [groupId].
  void addInvite(
    String groupId,
    String code, {
    required DateTime expiresAt,
    bool revoked = false,
  }) {
    invites[code] = FakeInvite(
      groupId: groupId,
      expiresAt: expiresAt,
      revoked: revoked,
    );
  }

  /// Puts [personId] in [groupId] as a member, as a friend joining on
  /// another phone would.
  void addMember(String groupId, String personId) =>
      _groups[groupId]!.members.add(personId);

  /// The group [personId] is in, or null.
  String? groupOf(String personId) {
    for (final entry in _groups.entries) {
      if (entry.value.members.contains(personId)) return entry.key;
    }
    return null;
  }

  @override
  Future<String?> myGroupId(String personId) async {
    await hold?.future;
    final failure = lookUpError;
    if (failure != null) throw failure;
    return groupOf(personId);
  }

  @override
  Future<CrewGroup> group(String groupId) async {
    groupReads++;
    await hold?.future;
    final failure = groupError;
    if (failure != null) throw failure;
    // As on the server, a group the caller isn't in can't be seen at all.
    final group = _groups[groupId];
    if (group == null || !group.members.contains(_me())) {
      throw const CrewFailure(CrewProblem.notAMember);
    }
    return CrewGroup(
      id: groupId,
      name: group.name,
      ownerId: group.ownerId,
      members: [
        for (var i = 0; i < group.members.length; i++)
          _member(group, group.members[i], i),
      ],
    );
  }

  CrewMember _member(_FakeGroup group, String id, int order) {
    final saved = profiles?.latest(id);
    final person = people[id];
    return CrewMember(
      id: id,
      firstName: saved?.firstName ?? person?.firstName ?? id,
      birthMonth: saved?.birthMonth ?? person?.birthMonth ?? 1,
      birthDay: saved?.birthDay ?? person?.birthDay ?? 1,
      role: id == group.ownerId ? CrewRole.owner : CrewRole.member,
      // Noon in Central, the tests' zone: never the machine's own clock.
      joinedAt: DateTime.utc(2026, 11, 1, 18).add(Duration(minutes: order)),
      joinOrder: order,
    );
  }

  @override
  Future<String> startGroup(String name) async {
    started.add(name);
    await hold?.future;
    final failure = startFailure;
    if (failure != null) throw failure;
    final me = _withProfile(_me());
    if (groupOf(me) != null) {
      throw const CrewFailure(CrewProblem.alreadyInGroup);
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.runes.length > groupNameMax) {
      throw const CrewFailure(CrewProblem.nameRefused);
    }
    return addGroup(name: trimmed, members: [me]);
  }

  @override
  Future<String> joinGroup(String code) async {
    joinedWith.add(code);
    await hold?.future;
    final failure = joinFailure;
    if (failure != null) throw failure;
    final me = _withProfile(_me());
    final typed = code.toUpperCase().replaceAll(RegExp(r'[\s-]+'), '');
    final invite = invites[typed];
    final mine = groupOf(me);
    if (mine != null) {
      if (invite != null && invite.groupId == mine) return mine;
      throw const CrewFailure(CrewProblem.alreadyInGroup);
    }
    if (invite == null) throw const CrewFailure(CrewProblem.codeNotFound);
    if (invite.revoked || !invite.expiresAt.isAfter(now)) {
      throw const CrewFailure(CrewProblem.codeExpired);
    }
    _groups[invite.groupId]!.members.add(me);
    return invite.groupId;
  }

  @override
  Future<GroupInvite> invite(String groupId) async {
    invitesAsked.add(groupId);
    await hold?.future;
    final failure = inviteFailure;
    if (failure != null) throw failure;
    final me = _me();
    if (!(_groups[groupId]?.members.contains(me) ?? false)) {
      throw const CrewFailure(CrewProblem.notAMember);
    }
    for (final entry in invites.entries) {
      final live = entry.value;
      if (live.groupId == groupId &&
          !live.revoked &&
          live.expiresAt.isAfter(now)) {
        return GroupInvite(code: entry.key, expiresAt: live.expiresAt);
      }
    }
    for (final old in invites.values) {
      if (old.groupId == groupId) old.revoked = true;
    }
    final code = _freshCode();
    final expiresAt = now.add(const Duration(days: 7));
    addInvite(groupId, code, expiresAt: expiresAt);
    return GroupInvite(code: code, expiresAt: expiresAt);
  }

  /// The first of [_codes] no invite has, then codes counted out of the
  /// invite alphabet, so no two invites ever share a code.
  String _freshCode() {
    for (final code in _codes) {
      if (!invites.containsKey(code)) return code;
    }
    for (var n = 0; ; n++) {
      final code = _countedCode(n);
      if (!invites.containsKey(code)) return code;
    }
  }

  /// [n] written in the invite alphabet, six characters long.
  static String _countedCode(int n) {
    final out = StringBuffer();
    var rest = n;
    for (var i = 0; i < 6; i++) {
      out.write(_alphabet[rest % _alphabet.length]);
      rest ~/= _alphabet.length;
    }
    return out.toString();
  }

  /// Codes handed out first, in turn, from the invite alphabet.
  static const _codes = ['K7Q2XM', 'P3R8TN', 'W4H9JC', 'B6D2FG'];

  /// The migration's invite alphabet: letters and digits that can't be
  /// misread, with no 0, O, 1, I or L (decision 4).
  static const _alphabet = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';

  /// Who is calling. Nobody signed in reads as the server not reached.
  String _me() {
    final me = caller();
    if (me == null) throw const CrewFailure(CrewProblem.unreachable);
    return me;
  }

  /// With [profiles], someone with no profile is refused.
  String _withProfile(String me) {
    final known = profiles;
    if (known != null && !known.has(me)) {
      throw const CrewFailure(CrewProblem.noProfile);
    }
    return me;
  }
}

class _FakeGroup {
  _FakeGroup({required this.name, required this.ownerId});

  final String name;
  final String ownerId;
  final members = <String>[];
}
