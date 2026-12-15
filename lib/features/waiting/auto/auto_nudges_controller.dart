import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/timing.dart';
import 'auto_nudges.dart';
import 'auto_nudges_providers.dart';

/// One event's automatic nudges, read once and set by the host from the
/// sheet (V2NudgeAuto).
///
/// A change shows at once and is sent with all five choices
/// (`set_auto_nudges`). When it doesn't get through, the choices go back to
/// the last ones the server took, unless a later change is already on its
/// way, and [change] answers false for the sheet to say so.
class AutoNudgesController extends AsyncNotifier<AutoNudges> {
  AutoNudgesController(this.eventId);

  final String eventId;

  /// The last choices the server took.
  AutoNudges? _saved;

  /// Counts the changes sent, so only the newest one's failure puts the
  /// choices back.
  int _sent = 0;

  @override
  Future<AutoNudges> build() async {
    final read = await ref
        .watch(autoNudgesRepositoryProvider)
        .read(eventId)
        .timeout(LoadingTiming.giveUpAfter);
    _saved = read;
    return read;
  }

  /// Sets the choices to [next]. True once the server took them; false
  /// when they went back.
  Future<bool> change(AutoNudges next) async {
    final shown = state.value;
    if (shown == null) return false;
    if (shown == next) return true;
    final mine = ++_sent;
    state = AsyncData(next);
    try {
      await ref
          .read(autoNudgesRepositoryProvider)
          .save(eventId, next)
          .timeout(LoadingTiming.giveUpAfter);
      _saved = next;
      return true;
    } catch (_) {
      final back = _saved;
      if (ref.mounted && mine == _sent && back != null) {
        state = AsyncData(back);
      }
      return false;
    }
  }
}
