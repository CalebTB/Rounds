import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../home_load.dart';
import 'saved_plans.dart';

/// Decides what Home shows: its own reads, or its saved plans (Sprint 15).
///
/// Offline, while Home's reads are loading or have failed with nothing to
/// show, the saved plans show as Home. Back online they stay while the
/// reads load again, so Home never drops to the skeleton between the two,
/// and give way once the reads land, or to the error state if they fail.
class SavedPlansFallback {
  bool _showing = false;

  /// Whether the last [shown] gave the saved plans.
  bool get showing => _showing;

  /// The load Home shows, given its own [load], the [saved] plans for this
  /// person and group, and whether the phone is [online].
  HomeLoad? shown({
    required HomeLoad? load,
    required SavedPlans? saved,
    required bool online,
  }) {
    if (load == null || saved == null || load.hasContent) {
      _showing = false;
    } else if (!online) {
      _showing = true;
    } else if (load.failed && !load.working) {
      _showing = false;
    }
    if (!_showing || saved == null) return load;
    return HomeLoad(
      group: AsyncData(saved.group),
      hasAnyEvent: AsyncData(saved.hasAnyEvent),
      upcoming: AsyncData(saved.upcoming),
    );
  }
}
