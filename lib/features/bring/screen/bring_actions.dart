import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/bring_failure.dart';
import '../state/bring_controller.dart';
import '../widgets/bring_faces.dart';
import 'bring_problem_toast.dart';
import '../../one_offs/event_crew.dart';
import '../../../core/setup/setup_gate.dart';

/// What the bring list's taps do: each change goes through the list's
/// controller, which shows it at once, and when it didn't happen a toast
/// says why (`sayBringProblem`).
///
/// It holds the app's providers, not the screen, so a toast still comes
/// when the screen has gone by the time the server answers.
class BringActions {
  BringActions.of(BuildContext context, this.eventId)
    : _container = ProviderScope.containerOf(context, listen: false),
      _toasts = ToastHost.maybeOf(context),
      _strings = AppLocalizations.of(context);

  final String eventId;
  final ProviderContainer _container;
  final ToastController? _toasts;
  final AppLocalizations _strings;

  BringController get _controller =>
      _container.read(bringControllerProvider(eventId).notifier);

  Future<void> claim(String slotId) async {
    final problem = await _controller.claim(slotId);
    _say(problem, slotId: slotId, retry: () => unawaited(claim(slotId)));
  }

  Future<void> undo(String slotId) async {
    final problem = await _controller.undo(slotId);
    _say(problem, slotId: slotId, retry: () => unawaited(undo(slotId)));
  }

  Future<void> remove(String slotId) async {
    final problem = await _controller.remove(slotId);
    _say(problem, slotId: slotId, retry: () => unawaited(remove(slotId)));
  }

  /// Adds [label]; the Add field says the problem, so its words can be
  /// sent again (`sayAddProblem`).
  Future<BringProblem?> add(String label) => _controller.add(label);

  void sayAddProblem(BringProblem problem, VoidCallback retry) =>
      _say(problem, retry: retry);

  void _say(
    BringProblem? problem, {
    String? slotId,
    required VoidCallback retry,
  }) {
    if (problem == null) return;
    sayBringProblem(
      _toasts,
      _strings,
      problem,
      retry: retry,
      takenBy: problem == BringProblem.taken && slotId != null
          ? _claimerOf(slotId)
          : null,
    );
  }

  /// The first name of whoever claims [slotId] now, as the list read again
  /// after the claim was turned away has it.
  String? _claimerOf(String slotId) {
    final list = _container.read(shownBringListProvider(eventId)).value;
    if (list == null) return null;
    final claimer = list.slots
        .where((slot) => slot.id == slotId)
        .firstOrNull
        ?.claimedBy;
    final crewOf = eventCrewOf(
      eventId: eventId,
      groupId: list.groupId,
      oneOffId: _container.read(currentOneOffIdProvider),
    );
    final crew = crewOf == null ? null : _container.read(crewOf).value;
    if (claimer == null || crew == null) return null;
    return BringFaces(crew).nameOf(claimer);
  }
}
