import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../chat_plan/plan_starter.dart';

/// What the chips ask of piece 4's plan actions (Chat piece 6, Builds 1
/// and 3): whether an action's form is built, and opening it, filled in
/// from the message. Behind an interface so a test, and a board shot, can
/// offer chips before pieces 4's forms are joined.
abstract interface class SuggestStarts {
  /// Whether [action] may be offered: its form is built.
  bool ready(PlanAction action);

  /// Opens [action]'s form for [source], filled in from [reading], exactly
  /// as the hold menu's action does. Completes once it closes: true when
  /// something was made.
  Future<bool> start(
    BuildContext context,
    PlanAction action,
    PlanSource source,
    PlanReading reading,
  );
}

/// The chips' way in: piece 4's `PlanStarter`, as the hold menu uses it.
class PlanStarterStarts implements SuggestStarts {
  const PlanStarterStarts();

  @override
  bool ready(PlanAction action) => PlanStarter.ready(action);

  @override
  Future<bool> start(
    BuildContext context,
    PlanAction action,
    PlanSource source,
    PlanReading reading,
  ) => PlanStarter.start(context, action, source, reading);
}

final suggestStartsProvider = Provider<SuggestStarts>(
  (ref) => const PlanStarterStarts(),
);
