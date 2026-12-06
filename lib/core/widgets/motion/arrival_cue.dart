import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Hands Motion 25's cue to every `RiseIn` under it (Dec 5): Home, built
/// under the spinning launch cover, holds its blocks until the overlap
/// opens, then they rise [distance] over [length], as the Motion 25 board
/// draws its cards (`kUp`: `space-6` over `durationBase`).
class ArrivalCue extends InheritedWidget {
  const ArrivalCue({
    super.key,
    required this.cue,
    required this.distance,
    required this.length,
    required super.child,
  });

  /// True once the blocks may rise.
  final ValueListenable<bool> cue;

  /// How far below its place each rising block starts, a space token.
  final double distance;

  /// How long each rise takes, a duration token.
  final Duration length;

  /// The nearest cue, without depending on it: it never changes.
  static ArrivalCue? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ArrivalCue>();

  @override
  bool updateShouldNotify(ArrivalCue oldWidget) => false;
}
