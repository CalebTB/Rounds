// Which of a group's passes `group_plus` answered with, so the pass page
// can say since when.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/pass/pass_since.dart';

PassDates _pass(
  int bought, {
  required int ends,
  int? grace,
  bool refunded = false,
}) => (
  createdAt: DateTime.utc(2027, bought),
  expiresAt: DateTime.utc(2027, ends),
  graceUntil: grace == null ? null : DateTime.utc(2027, grace),
  refunded: refunded,
);

void main() {
  DateTime? since(PassState state, int? until, List<PassDates> passes) =>
      passSince(
        state: state,
        until: until == null ? null : DateTime.utc(2027, until),
        passes: passes,
      );

  test('on, it is the one that ends when the answer does', () {
    final passes = [_pass(1, ends: 3), _pass(2, ends: 8), _pass(4, ends: 6)];
    expect(since(PassState.active, 8, passes), DateTime.utc(2027, 2));
  });

  test('a refunded one that would have ended then is not it', () {
    final passes = [_pass(5, ends: 8, refunded: true), _pass(2, ends: 8)];
    expect(since(PassState.active, 8, passes), DateTime.utc(2027, 2));
  });

  test('in the days of grace it is the one whose grace ends then', () {
    final passes = [_pass(1, ends: 6), _pass(2, ends: 5, grace: 6)];
    expect(since(PassState.grace, 6, passes), DateTime.utc(2027, 2));
  });

  test('ended, it is the one that ended last, whenever the answer says it '
      'did', () {
    final passes = [
      _pass(1, ends: 9, refunded: true),
      _pass(2, ends: 5),
      _pass(3, ends: 6, grace: 7),
    ];
    // Refunded in April, so the answer ends there.
    expect(since(PassState.lapsed, 4, passes), DateTime.utc(2027));
    expect(
      since(PassState.lapsed, 7, passes.sublist(1)),
      DateTime.utc(2027, 3),
    );
  });

  test('two that end together: the later bought, as the server picks', () {
    final passes = [_pass(3, ends: 8), _pass(1, ends: 8)];
    expect(since(PassState.active, 8, passes), DateTime.utc(2027, 3));
  });

  test('with none, or none that fits, there is no day', () {
    expect(since(PassState.none, null, []), isNull);
    expect(since(PassState.lapsed, 4, []), isNull);
    expect(since(PassState.active, 9, [_pass(1, ends: 8)]), isNull);
  });
}
