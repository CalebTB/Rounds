import 'package:material_ui/material_ui.dart';

import 'plan_reading.dart';
import 'plan_source.dart';

/// How one plan action opens its form (Chat piece 4, Builds 3 to 6), filled
/// in from the message. One per action, each in its own file and owned by
/// the part that builds it (`chat-4-6-together.md`): `start_bring.dart`
/// (Part B), `start_split.dart`, `start_event.dart` and `start_poll.dart`
/// (Part C).
abstract interface class PlanStart {
  /// Whether its form is built. The hold menu and piece 6's chips offer an
  /// action only once it is.
  bool get ready;

  /// Opens the form for [source], filled in from [reading], over
  /// [context]'s screen. Completes once the form closes: true when
  /// something was made (and its line written), false when the person
  /// backed out, which leaves no trace.
  Future<bool> start(
    BuildContext context,
    PlanSource source,
    PlanReading reading,
  );
}
