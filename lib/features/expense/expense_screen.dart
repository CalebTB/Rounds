import 'package:material_ui/material_ui.dart';

/// One cost (MvpExpense, MvpExpenseMine): who is in and who has paid.
///
/// Sprint 10's contract: a builder fills this in from its board.
class ExpenseScreen extends StatelessWidget {
  const ExpenseScreen({super.key, required this.expenseId});

  final String expenseId;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
