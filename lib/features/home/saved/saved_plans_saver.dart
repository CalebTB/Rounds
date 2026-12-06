import '../../../core/clock/clock.dart';
import 'saved_plans.dart';
import 'saved_plans_store.dart';

/// Writes Home's plans to the phone each time they land, stamped with the
/// app's clock, but not the same plans twice in a row (Sprint 15). A write
/// that fails is let go: Home goes on, and the next load tries again.
class SavedPlansSaver {
  SavedPlansSaver({
    required SavedPlansStore store,
    required Clock clock,
    void Function()? onSaved,
  }) : _store = store,
       _clock = clock,
       _onSaved = onSaved;

  final SavedPlansStore _store;
  final Clock _clock;
  final void Function()? _onSaved;

  /// The plans written last, or being written.
  SavedPlans? _last;

  /// Saves [plans], with `savedAt` as now, unless they are the plans
  /// saved last.
  Future<void> save(SavedPlans Function(DateTime now) plans) async {
    final next = plans(_clock.now());
    final last = _last;
    if (last != null && last.samePlansAs(next)) return;
    _last = next;
    try {
      await _store.write(next);
      _onSaved?.call();
    } catch (_) {
      // Not kept this time; the next load writes them.
      if (identical(_last, next)) _last = null;
    }
  }
}
