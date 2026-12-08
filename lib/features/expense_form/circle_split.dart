import '../circles/circle.dart';
import 'expense_event_choice.dart';

/// Who a cost on [event] can be split with, by id, or null when anyone in
/// the group can be (Sprint 16.5).
///
/// An event for a circle is seen only by its people, so its cost is split
/// only between them: the circle's members as [circles] has them, the
/// payer always among them. While the person's circles aren't read, or
/// when the circle is gone from them (deleted), it is those going and the
/// payer, who are sure to be among its people.
Set<String>? circleSplitIds(
  ExpenseEventChoice? event,
  List<Circle> circles, {
  required String payerId,
}) {
  final circleId = event?.circleId;
  if (event == null || circleId == null) return null;
  for (final circle in circles) {
    if (circle.id == circleId) return {...circle.memberIds, payerId};
  }
  return {...event.goingIds, payerId};
}
