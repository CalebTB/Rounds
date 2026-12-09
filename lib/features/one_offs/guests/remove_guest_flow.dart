import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../event/guest_list.dart';
import '../../events/events_providers.dart';
import '../../manage/ask_first_sheet.dart';
import '../one_offs_providers.dart';

/// The host taps a guest (V2GuestRemove, Sprint 17): the same sheet as
/// removing a member from a group, "Remove Tess?", saying the invite link
/// still works, then `remove_guest`. The list is read again, and a toast
/// says how it went, with Retry when it didn't. The guest isn't told.
///
/// [context] is the guest list's screen. Members of a group and the host
/// have no guest row, so they are never offered.
Future<void> removeGuest(
  BuildContext context, {
  required String eventId,
  required String eventTitle,
  required GuestRow row,
}) async {
  final guestId = row.guestId;
  if (guestId == null || row.isHost) return;
  final strings = AppLocalizations.of(context);
  final name = row.member.firstName;
  final container = ProviderScope.containerOf(context, listen: false);
  final toasts = ToastHost.maybeOf(context);
  final yes = await askFirst(
    context,
    title: strings.guestRemoveTitle(name),
    message: strings.guestRemoveMessage(name, eventTitle),
    confirmLabel: strings.guestRemoveConfirm(name),
  );
  if (yes) await _remove(container, toasts, strings, eventId, guestId, name);
}

Future<void> _remove(
  ProviderContainer container,
  ToastController? toasts,
  AppLocalizations strings,
  String eventId,
  String guestId,
  String name,
) async {
  try {
    await container
        .read(oneOffsRepositoryProvider)
        .removeGuest(guestId)
        .timeout(LoadingTiming.giveUpAfter);
  } catch (_) {
    toasts?.show(
      AppToastMessage.problem(
        strings.guestRemoveFailed(name),
        onRetry: () => unawaited(
          _remove(container, toasts, strings, eventId, guestId, name),
        ),
      ),
    );
    return;
  }
  container
    ..invalidate(eventPeopleProvider(eventId))
    ..invalidate(eventDetailProvider(eventId));
  toasts?.show(AppToastMessage.confirm(strings.guestRemoved(name)));
}
