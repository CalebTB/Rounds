import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../circles/circle.dart';
import '../circles/circles_providers.dart';
import '../crew/crew_group.dart';
import '../events/event_detail.dart';
import '../events/events_providers.dart';
import '../money/expense.dart';
import '../money/money_crew.dart';
import '../money/money_providers.dart';
import '../money/money_scope.dart';

/// What Add expense opens with, as far as it is read: the group's active
/// members, the event it was opened from, and the cost being changed.
class ExpenseLoad {
  const ExpenseLoad({
    required this.crew,
    required this.circles,
    required this.costCircleId,
    required this.event,
    required this.expense,
    required this.failed,
    required this.working,
  });

  /// Reads them through their repositories' providers: the crew always,
  /// [eventId]'s detail when opened from it (who is going), [expenseId]'s
  /// cost when changing it. With no [scope] yet it is still loading.
  ///
  /// Inside a one-off ([MoneyScope.event], Sprint 17) the crew is its
  /// people with accounts, and there are no circles.
  ///
  /// The person's circles, and the circle of a changed cost's event, are
  /// read alongside without holding the form back: until they are, a
  /// circle's event offers those going and the payer.
  factory ExpenseLoad.watch(
    WidgetRef ref, {
    required MoneyScope? scope,
    required String? eventId,
    required String? expenseId,
  }) {
    final groupId = scope?.groupId;
    final crewOf = moneyCrewOf(scope);
    final loads = <AsyncValue<Object?>>[
      if (crewOf != null) ref.watch(crewOf),
      if (eventId != null) ref.watch(eventDetailProvider(eventId)),
      if (expenseId != null) ref.watch(expenseProvider(expenseId)),
    ];
    return ExpenseLoad(
      crew: crewOf == null ? null : ref.watch(crewOf).value,
      circles: groupId == null
          ? null
          : ref.watch(groupCirclesProvider(groupId)).value,
      costCircleId: switch (expenseId == null
          ? null
          : ref.watch(expenseProvider(expenseId)).value) {
        final expense? =>
          ref.watch(eventDetailProvider(expense.eventId)).value?.event.circleId,
        null => null,
      },
      event: eventId == null
          ? null
          : ref.watch(eventDetailProvider(eventId)).value,
      expense: expenseId == null
          ? null
          : ref.watch(expenseProvider(expenseId)).value,
      failed: loads.any((load) => load.hasError && !load.hasValue),
      working: scope == null || loads.any((load) => load.isLoading),
    );
  }

  final CrewGroup? crew;

  /// The person's circles in the group, once read.
  final List<Circle>? circles;

  /// Changing a cost: the circle its event is for, once the event is read
  /// and when it is for one.
  final String? costCircleId;
  final EventDetail? event;
  final Expense? expense;

  /// Whether a read failed with nothing to show.
  final bool failed;

  /// Whether a read is still running.
  final bool working;
}
