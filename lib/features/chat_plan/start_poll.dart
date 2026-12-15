import 'package:material_ui/material_ui.dart';

import 'plan_reading.dart';
import 'plan_source.dart';
import 'plan_start.dart';

/// Opens Start a date poll, Find a date (V2PollFromChat), filled in from the message (Chat piece 4). Part C's.
///
/// Part G's stand-in until Part C fills it in: not [ready], and opens
/// nothing.
class StartPoll implements PlanStart {
  const StartPoll();

  @override
  bool get ready => false;

  @override
  Future<bool> start(
    BuildContext context,
    PlanSource source,
    PlanReading reading,
  ) async => false;
}
