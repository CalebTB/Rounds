import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../models/bring_list.dart';
import '../models/slot.dart';
import '../widgets/bring_faces.dart';
import 'bring_actions.dart';

/// Removes [slot] from the bring list.
///
/// Something still open, or something you claim yourself, goes at once.
/// Something a friend claims, which only the host can remove, asks first,
/// since that friend is told (Sprint 12, decision 4: the shared ask-first
/// sheet, "Remove Turkey?", "Jordan will be told.", Remove or Keep it).
Future<void> removeFromBring(
  BuildContext context, {
  required BringActions actions,
  required BringList list,
  required Slot slot,
  required BringFaces faces,
}) async {
  final claimer = slot.claimedBy;
  if (claimer == null || claimer == list.personId) {
    return actions.remove(slot.id);
  }
  final strings = AppLocalizations.of(context);
  final name = faces.nameOf(claimer);
  final remove = await showAppConfirmSheet<bool>(
    context,
    title: strings.bringRemoveTitle(slot.label),
    message: name == null
        ? strings.bringRemoveBodySomeone
        : strings.bringRemoveBody(name),
    confirmLabel: strings.bringRemoveConfirm,
    cancelLabel: strings.bringRemoveKeep,
    confirmTone: AppButtonTone.danger,
    onConfirm: () async => true,
  );
  if (remove ?? false) unawaited(actions.remove(slot.id));
}
