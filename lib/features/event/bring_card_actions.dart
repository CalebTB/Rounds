import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../bring/data/bring_failure.dart';
import '../bring/state/bring_controller.dart';
import '../bring/widgets/bring_faces.dart';
import '../../core/setup/setup_gate.dart';
import '../crew/crew_group.dart';
import '../one_offs/event_crew.dart';

/// Claim and Undo from the event page's Bring list card, in place: the
/// tile changes at once and saves behind (`BringController`). When it
/// doesn't save, a toast says so: "Jordan claimed it first." when a
/// friend won the thing, and otherwise "Couldn’t save…" with Retry.
///
/// It holds the app's own [container] and [toasts], which outlive the
/// card, so a Retry still works after the card has gone.
class BringCardActions {
  const BringCardActions({
    required this.eventId,
    required this.container,
    required this.toasts,
    required this.strings,
  });

  final String eventId;
  final ProviderContainer container;
  final ToastController? toasts;
  final AppLocalizations strings;

  BringController get _bring =>
      container.read(bringControllerProvider(eventId).notifier);

  /// Claims [slotId] for you.
  Future<void> claim(String slotId) async {
    final problem = await _bring.claim(slotId);
    if (problem == null) return;
    if (problem == BringProblem.taken) {
      toasts?.show(AppToastMessage.confirm(_takenBy(slotId)));
      return;
    }
    _couldntSave(() => claim(slotId));
  }

  /// Gives your claim on [slotId] back.
  Future<void> undo(String slotId) async {
    final problem = await _bring.undo(slotId);
    if (problem == null) return;
    _couldntSave(() => undo(slotId));
  }

  void _couldntSave(void Function() retry) => toasts?.show(
    AppToastMessage.problem(strings.bringCouldntSave, onRetry: retry),
  );

  /// Who claimed [slotId] first, from the list as read again.
  String _takenBy(String slotId) {
    final list = container.read(shownBringListProvider(eventId)).value;
    final crew = list == null ? null : _crewOf(list.groupId);
    final claimer = list?.slots
        .where((slot) => slot.id == slotId)
        .firstOrNull
        ?.claimedBy;
    final name = claimer == null || crew == null
        ? null
        : BringFaces(crew).nameOf(claimer);
    return name == null
        ? strings.bringTakenBySomeone
        : strings.bringTakenBy(name);
  }

  /// The crew whose names the list's claimers are read from.
  CrewGroup? _crewOf(String? groupId) {
    final crewOf = eventCrewOf(
      eventId: eventId,
      groupId: groupId,
      oneOffId: container.read(currentOneOffIdProvider),
    );
    return crewOf == null ? null : container.read(crewOf).value;
  }
}
