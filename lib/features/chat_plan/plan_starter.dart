import 'package:material_ui/material_ui.dart';

import 'plan_action.dart';
import 'plan_reading.dart';
import 'plan_source.dart';
import 'plan_start.dart';
import 'start_bring.dart';
import 'start_event.dart';
import 'start_poll.dart';
import 'start_split.dart';

export 'plan_action.dart';
export 'plan_reading.dart';
export 'plan_source.dart';

/// Opens the form for a plan action, filled in from a message (Chat piece
/// 4, Builds 3 to 6). The hold menu (Part B) and piece 6's chips both come
/// through here, so an action opens the same form whichever way it's
/// tapped.
abstract final class PlanStarter {
  static const Map<PlanAction, PlanStart> _starts = {
    PlanAction.bring: StartBring(),
    PlanAction.split: StartSplit(),
    PlanAction.event: StartEvent(),
    PlanAction.poll: StartPoll(),
  };

  /// Whether [action]'s form is built yet: an action is offered only once
  /// it is.
  static bool ready(PlanAction action) => _starts[action]!.ready;

  /// Opens [action]'s form for [source], filled in from [reading].
  /// Completes once it closes: true when something was made.
  static Future<bool> start(
    BuildContext context,
    PlanAction action,
    PlanSource source,
    PlanReading reading,
  ) => _starts[action]!.start(context, source, reading);
}
