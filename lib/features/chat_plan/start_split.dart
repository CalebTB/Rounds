import 'package:material_ui/material_ui.dart';

import 'plan_reading.dart';
import 'plan_source.dart';
import 'plan_start.dart';

/// Opens Split it, money-1's Split the cost (V2ExpenseFromChat), filled in from the message (Chat piece 4). Part C's.
///
/// Part G's stand-in until Part C fills it in: not [ready], and opens
/// nothing.
class StartSplit implements PlanStart {
  const StartSplit();

  @override
  bool get ready => false;

  @override
  Future<bool> start(
    BuildContext context,
    PlanSource source,
    PlanReading reading,
  ) async => false;
}
