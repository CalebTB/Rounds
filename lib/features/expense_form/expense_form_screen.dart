import 'package:material_ui/material_ui.dart';

/// Add expense (MvpExpenseNew and its states, Motion 16), and the same form filled in to change a cost (expenseId). Opened from an event, eventId is filled in.
///
/// Sprint 10's contract: a builder fills this in from its board.
class ExpenseFormScreen extends StatelessWidget {
  const ExpenseFormScreen({super.key, this.eventId, this.expenseId});

  /// The event to fill in, when opened from one.
  final String? eventId;

  /// The cost to change; null to add one.
  final String? expenseId;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
