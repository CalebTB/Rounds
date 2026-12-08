import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/circles/circle.dart';
import 'package:rounds/features/circles/circle_failure.dart';
import 'package:rounds/features/circles/supabase_circles_repository.dart';

void main() {
  test('a group_circles row reads as a circle, oldest member first', () {
    final circle = circleFromRow({
      'id': 'c1',
      'name': 'Climbers',
      'creator_id': 'sam',
      'member_count': 3,
      'member_ids': ['sam', 'alex', 'priya'],
    });
    expect(
      circle,
      const Circle(
        id: 'c1',
        name: 'Climbers',
        creatorId: 'sam',
        memberIds: ['sam', 'alex', 'priya'],
      ),
    );
    expect(circle.memberCount, 3);
    expect(circle.isCreator('sam'), isTrue);
    expect(circle.isCreator('alex'), isFalse);
  });

  test('each circle error code reads as its problem', () {
    expect(circleProblemForCode('RD006'), CircleProblem.notAMember);
    expect(circleProblemForCode('RD049'), CircleProblem.circleNotFound);
    expect(circleProblemForCode('RD050'), CircleProblem.needsPeople);
    expect(circleProblemForCode('RD051'), CircleProblem.notCreator);
    expect(circleProblemForCode('RD023'), CircleProblem.memberGone);
    expect(circleProblemForCode('23514'), CircleProblem.nameRefused);
    expect(circleProblemForCode('RD001'), CircleProblem.unreachable);
    expect(circleProblemForCode(null), CircleProblem.unreachable);
  });
}
