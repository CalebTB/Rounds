import 'dart:async';

import 'package:rounds/features/groups/last_group_store.dart';

/// The last selected group in memory, one per person, with every write
/// kept for the tests to check. Set [failure] to make every call throw, or
/// [hold] to keep them waiting.
class FakeLastGroupStore implements LastGroupStore {
  FakeLastGroupStore([Map<String, String>? groups]) : groups = {...?groups};

  /// By person.
  final Map<String, String> groups;
  final written = <String>[];

  Object? failure;
  Completer<void>? hold;

  @override
  Future<String?> read(String personId) async {
    await _check();
    return groups[personId];
  }

  @override
  Future<void> write(String personId, String groupId) async {
    await _check();
    written.add(groupId);
    groups[personId] = groupId;
  }

  @override
  Future<void> clear(String personId) async {
    await _check();
    groups.remove(personId);
  }

  Future<void> _check() async {
    await hold?.future;
    final refused = failure;
    if (refused != null) throw refused;
  }
}
