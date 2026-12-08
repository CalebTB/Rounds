import 'package:rounds/features/circles/circle.dart';
import 'package:rounds/features/circles/circle_failure.dart';
import 'package:rounds/features/circles/circles_repository.dart';

/// The caller's circles, by group id, as a test sets them in [circles]:
/// enough for New event's Who's it for and the cost form. Making,
/// changing and deleting a circle aren't faked here.
class FakeCirclesRepository implements CirclesRepository {
  FakeCirclesRepository([Map<String, List<Circle>>? circles])
    : circles = circles ?? {};

  /// The caller's circles in each group, by the group's id, oldest first.
  final Map<String, List<Circle>> circles;

  /// While true, every read fails as `unreachable`.
  bool unreachable = false;

  @override
  Future<List<Circle>> groupCircles(String groupId) async {
    if (unreachable) throw const CircleFailure(CircleProblem.unreachable);
    return List.unmodifiable(circles[groupId] ?? const <Circle>[]);
  }

  @override
  Future<String> create({
    required String groupId,
    required String name,
    required List<String> personIds,
  }) => throw UnimplementedError('Not faked');

  @override
  Future<void> update({
    required String circleId,
    required String name,
    required List<String> personIds,
  }) => throw UnimplementedError('Not faked');

  @override
  Future<void> delete(String circleId) => throw UnimplementedError('Not faked');
}
