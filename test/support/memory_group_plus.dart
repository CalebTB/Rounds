import 'dart:async';

import 'package:rounds/core/config/group_plus_memory.dart';

/// Whether each group had Rounds+, in memory, as the phone keeps it: one
/// person's at a time, by `'<person id>:<group id>'`. With [failure] set
/// every call throws it; while [hold] is set a read waits on it.
class MemoryGroupPlus implements GroupPlusMemory {
  MemoryGroupPlus([Map<String, bool>? kept]) : kept = {...?kept};

  /// What is kept now.
  final Map<String, bool> kept;

  /// Every person forgotten, in order.
  final forgotten = <String>[];

  Object? failure;
  Completer<void>? hold;

  static String keyFor(String personId, String groupId) => '$personId:$groupId';

  @override
  Future<bool?> read({
    required String personId,
    required String groupId,
  }) async {
    await hold?.future;
    _check();
    return kept[keyFor(personId, groupId)];
  }

  @override
  Future<void> remember({
    required String personId,
    required String groupId,
    required bool hasPlus,
  }) async {
    _check();
    kept
      ..removeWhere((key, _) => !key.startsWith('$personId:'))
      ..[keyFor(personId, groupId)] = hasPlus;
  }

  @override
  Future<void> forget(String personId) async {
    _check();
    forgotten.add(personId);
    kept.removeWhere((key, _) => key.startsWith('$personId:'));
  }

  void _check() {
    final thrown = failure;
    if (thrown != null) throw thrown;
  }
}
