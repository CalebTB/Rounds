import 'dart:async';

import 'package:rounds/features/member/blocks_repository.dart';
import 'package:rounds/features/member/reports_repository.dart';

/// Blocks in memory: each blocker sees only their own.
///
/// [failure] makes the writes fail; [readFailure] makes [isBlocked] fail.
/// While [hold] is set, every call waits on it first.
class FakeBlocksRepository implements BlocksRepository {
  final _blocks = <({String blockerId, String personId})>{};

  MemberActionFailure? failure;
  MemberActionFailure? readFailure;
  Completer<void>? hold;

  /// Every block and unblock asked for, in order.
  final asked = <String>[];

  /// Puts a block in place, as one made earlier would be.
  void addBlock(String blockerId, String personId) =>
      _blocks.add((blockerId: blockerId, personId: personId));

  bool has(String blockerId, String personId) =>
      _blocks.contains((blockerId: blockerId, personId: personId));

  @override
  Future<bool> isBlocked({
    required String blockerId,
    required String personId,
  }) async {
    await hold?.future;
    final refused = readFailure;
    if (refused != null) throw refused;
    return has(blockerId, personId);
  }

  @override
  Future<void> block({
    required String blockerId,
    required String personId,
  }) async {
    asked.add('block $personId');
    await hold?.future;
    final refused = failure;
    if (refused != null) throw refused;
    addBlock(blockerId, personId);
  }

  @override
  Future<void> unblock({
    required String blockerId,
    required String personId,
  }) async {
    asked.add('unblock $personId');
    await hold?.future;
    final refused = failure;
    if (refused != null) throw refused;
    _blocks.remove((blockerId: blockerId, personId: personId));
  }
}

/// Reports in memory.
class FakeReportsRepository implements ReportsRepository {
  MemberActionFailure? failure;
  Completer<void>? hold;

  /// Every report sent, in order.
  final sent = <({String reporterId, String personId})>[];

  @override
  Future<void> reportMember({
    required String reporterId,
    required String personId,
  }) async {
    await hold?.future;
    final refused = failure;
    if (refused != null) throw refused;
    sent.add((reporterId: reporterId, personId: personId));
  }
}
