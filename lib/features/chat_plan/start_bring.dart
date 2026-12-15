import 'package:material_ui/material_ui.dart';

import 'plan_reading.dart';
import 'plan_source.dart';
import 'plan_start.dart';

/// Opens Add to bring list's sheet (V2BringFromChat), filled in from the message (Chat piece 4). Part B's.
///
/// Part G's stand-in until Part B fills it in: not [ready], and opens
/// nothing.
class StartBring implements PlanStart {
  const StartBring();

  @override
  bool get ready => false;

  @override
  Future<bool> start(
    BuildContext context,
    PlanSource source,
    PlanReading reading,
  ) async => false;
}
