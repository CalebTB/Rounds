import 'dart:async';

import 'package:rounds/features/circles/circle.dart';
import 'package:rounds/features/circles/circle_failure.dart';
import 'package:rounds/features/circles/circles_repository.dart';

/// Circles in memory, as the circles migration keeps them: the caller
/// only ever reads the circles they're in, a new one has the caller as
/// its creator and first member, and only the creator changes or deletes
/// one.
///
/// [failure] makes every call throw it, as [unreachable] does with the
/// server not reached; [hold] keeps a call waiting until it completes.
/// With no [caller], every circle reads as the caller's, which is enough
/// for New event's Who's it for and the cost form.
class FakeCirclesRepository implements CirclesRepository {
  FakeCirclesRepository({this.caller});

  final String? Function()? caller;

  /// Every circle, by group id, oldest first.
  final circles = <String, List<Circle>>{};

  Object? failure;

  bool get unreachable => failure != null;
  set unreachable(bool value) =>
      failure = value ? const CircleFailure(CircleProblem.unreachable) : null;
  Completer<void>? hold;
  int reads = 0;

  /// Each create, update and delete, in order.
  final changes = <String>[];

  var _next = 0;

  /// Puts a circle in [groupId] started by [creatorId], with [memberIds]
  /// after them, and returns its id.
  String addCircle({
    required String groupId,
    required String name,
    required String creatorId,
    List<String> memberIds = const [],
  }) {
    final id = 'circle-${++_next}';
    (circles[groupId] ??= []).add(
      Circle(
        id: id,
        name: name,
        creatorId: creatorId,
        memberIds: [creatorId, ...memberIds.where((m) => m != creatorId)],
      ),
    );
    return id;
  }

  /// The circle with [circleId], whoever is in it.
  Circle? circle(String circleId) {
    for (final list in circles.values) {
      for (final circle in list) {
        if (circle.id == circleId) return circle;
      }
    }
    return null;
  }

  @override
  Future<List<Circle>> groupCircles(String groupId) async {
    reads++;
    await _gate();
    final who = caller;
    final all = circles[groupId] ?? const <Circle>[];
    if (who == null) return List.unmodifiable(all);
    final me = who();
    return [
      for (final circle in all)
        if (circle.memberIds.contains(me)) circle,
    ];
  }

  @override
  Future<String> create({
    required String groupId,
    required String name,
    required List<String> personIds,
  }) async {
    changes.add('create $name');
    await _gate();
    final me = caller!()!;
    if (personIds.where((id) => id != me).isEmpty) {
      throw const CircleFailure(CircleProblem.needsPeople);
    }
    return addCircle(
      groupId: groupId,
      name: name.trim(),
      creatorId: me,
      memberIds: personIds,
    );
  }

  @override
  Future<void> update({
    required String circleId,
    required String name,
    required List<String> personIds,
  }) async {
    changes.add('update $circleId $name');
    await _gate();
    final (groupId, index, old) = _mine(circleId);
    if (personIds.where((id) => id != old.creatorId).isEmpty) {
      throw const CircleFailure(CircleProblem.needsPeople);
    }
    circles[groupId]![index] = Circle(
      id: old.id,
      name: name.trim(),
      creatorId: old.creatorId,
      memberIds: [
        old.creatorId,
        ...personIds.where((id) => id != old.creatorId),
      ],
    );
  }

  @override
  Future<void> delete(String circleId) async {
    changes.add('delete $circleId');
    await _gate();
    final (groupId, index, _) = _mine(circleId);
    circles[groupId]!.removeAt(index);
  }

  Future<void> _gate() async {
    await hold?.future;
    final refused = failure;
    if (refused != null) throw refused;
  }

  /// The caller's own circle, or the failure the server would give.
  (String, int, Circle) _mine(String circleId) {
    final me = caller?.call();
    for (final MapEntry(key: groupId, value: list) in circles.entries) {
      final index = list.indexWhere((c) => c.id == circleId);
      if (index < 0) continue;
      final circle = list[index];
      if (!circle.memberIds.contains(me)) break;
      if (!circle.isCreator(me)) {
        throw const CircleFailure(CircleProblem.notCreator);
      }
      return (groupId, index, circle);
    }
    throw const CircleFailure(CircleProblem.circleNotFound);
  }
}
