import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../crew/crew_group.dart';
import '../crew/crew_providers.dart';
import '../events/event_detail.dart';
import '../events/events_providers.dart';
import '../money/expense.dart';
import '../money/money_providers.dart';

/// What Add expense opens with, as far as it is read: the group's active
/// members, the event it was opened from, and the cost being changed.
class ExpenseLoad {
  const ExpenseLoad({
    required this.crew,
    required this.event,
    required this.expense,
    required this.failed,
    required this.working,
  });

  /// Reads them through their repositories' providers: the crew always,
  /// [eventId]'s detail when opened from it (who is going), [expenseId]'s
  /// cost when changing it. With no [groupId] yet it is still loading.
  factory ExpenseLoad.watch(
    WidgetRef ref, {
    required String? groupId,
    required String? eventId,
    required String? expenseId,
  }) {
    final loads = <AsyncValue<Object?>>[
      if (groupId != null) ref.watch(crewGroupProvider(groupId)),
      if (eventId != null) ref.watch(eventDetailProvider(eventId)),
      if (expenseId != null) ref.watch(expenseProvider(expenseId)),
    ];
    return ExpenseLoad(
      crew: groupId == null
          ? null
          : ref.watch(crewGroupProvider(groupId)).value,
      event: eventId == null
          ? null
          : ref.watch(eventDetailProvider(eventId)).value,
      expense: expenseId == null
          ? null
          : ref.watch(expenseProvider(expenseId)).value,
      failed: loads.any((load) => load.hasError && !load.hasValue),
      working: groupId == null || loads.any((load) => load.isLoading),
    );
  }

  final CrewGroup? crew;
  final EventDetail? event;
  final Expense? expense;

  /// Whether a read failed with nothing to show.
  final bool failed;

  /// Whether a read is still running.
  final bool working;
}
