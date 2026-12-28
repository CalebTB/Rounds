import 'group_pass.dart';

/// One row of `group_passes`, as far as telling a group's passes apart
/// takes.
typedef PassDates = ({
  DateTime createdAt,
  DateTime expiresAt,
  DateTime? graceUntil,
  bool refunded,
});

/// When the pass `group_plus` answered with was first bought, out of all
/// the group's [passes]. `group_plus` doesn't say which one it read, so it
/// is found again the way the server picks it: the one that is on and ends
/// at [until]; with none on, the one that ended last. Null when no row
/// fits, as when a pass changed between the two reads.
DateTime? passSince({
  required PassState state,
  required DateTime? until,
  required List<PassDates> passes,
}) {
  final fitting = switch (state) {
    PassState.none => const <PassDates>[],
    PassState.active => [
      for (final pass in passes)
        if (!pass.refunded && _same(pass.expiresAt, until)) pass,
    ],
    PassState.grace => [
      for (final pass in passes)
        if (!pass.refunded && _same(pass.graceUntil, until)) pass,
    ],
    PassState.lapsed => passes,
  };
  if (fitting.isEmpty) return null;
  return fitting.reduce(_laterOf).createdAt;
}

bool _same(DateTime? a, DateTime? b) =>
    a != null && b != null && a.isAtSameMomentAs(b);

PassDates _laterOf(PassDates a, PassDates b) {
  final ends = _endOf(a).compareTo(_endOf(b));
  if (ends != 0) return ends > 0 ? a : b;
  return a.createdAt.isAfter(b.createdAt) ? a : b;
}

DateTime _endOf(PassDates pass) {
  final grace = pass.graceUntil;
  return grace != null && grace.isAfter(pass.expiresAt)
      ? grace
      : pass.expiresAt;
}
