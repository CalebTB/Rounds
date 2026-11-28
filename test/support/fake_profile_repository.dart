import 'dart:async';

import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:rounds/features/profile/profile_repository.dart';

/// Profiles in memory: who has one, and every save, in order.
///
/// With [lookUpError] set, asking whether someone has a profile fails with
/// it; with [saveFailure] set, each save fails with it. While [hold] is
/// set, every call waits on it first.
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({Iterable<String> withProfile = const []})
    : _made = {...withProfile};

  /// All seven test people already have a profile.
  factory FakeProfileRepository.everyone() =>
      FakeProfileRepository(withProfile: [for (final p in testPeople) p.id]);

  final Set<String> _made;

  /// Every save, in order, with whose it was.
  final saved = <({String personId, ProfileDraft profile})>[];

  Object? lookUpError;
  ProfileSaveFailure? saveFailure;
  Completer<void>? hold;
  int lookUps = 0;

  bool has(String personId) => _made.contains(personId);

  /// The last profile [personId] saved, or null.
  ProfileDraft? latest(String personId) {
    for (final save in saved.reversed) {
      if (save.personId == personId) return save.profile;
    }
    return null;
  }

  @override
  Future<bool> hasProfile(String personId) async {
    lookUps++;
    await hold?.future;
    final failure = lookUpError;
    if (failure != null) throw failure;
    return _made.contains(personId);
  }

  @override
  Future<void> saveProfile(String personId, ProfileDraft profile) async {
    await hold?.future;
    saved.add((personId: personId, profile: profile));
    final failure = saveFailure;
    if (failure != null) throw failure;
    _made.add(personId);
  }
}
