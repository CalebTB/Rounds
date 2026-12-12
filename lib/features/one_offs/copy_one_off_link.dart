import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/links/event_links.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'one_offs_providers.dart';

/// Copy invite link on a one-off's More menu (Sprint 17): puts the event's
/// own guest link (`EventLinks`) on the phone's clipboard, the one its
/// Guests tab copies, with a light haptic and a toast. A one-off has no
/// group, so the group's invite (`copyGroupInviteLink`) would be another
/// group's: the one picked last.
///
/// Only the host can read the link (`event_link`), so only the host's menu
/// offers it. When the link can't be had, or takes past
/// `LoadingTiming.giveUpAfter`, a problem toast says so and its Retry asks
/// again. [context] is the screen under the menu.
Future<void> copyOneOffLink(BuildContext context, {required String eventId}) {
  return _copy(
    ProviderScope.containerOf(context, listen: false),
    AppLocalizations.of(context),
    ToastHost.maybeOf(context),
    eventId,
  );
}

Future<void> _copy(
  ProviderContainer container,
  AppLocalizations strings,
  ToastController? toasts,
  String eventId,
) async {
  String? code;
  try {
    code = await container
        .read(oneOffsRepositoryProvider)
        .eventLink(eventId)
        .timeout(LoadingTiming.giveUpAfter);
  } catch (_) {
    code = null;
  }
  if (code == null) {
    toasts?.show(
      AppToastMessage.problem(
        strings.eventMenuCopyInviteLinkFailed,
        onRetry: () => unawaited(_copy(container, strings, toasts, eventId)),
      ),
    );
    return;
  }
  await Clipboard.setData(
    ClipboardData(text: EventLinks.build(code).toString()),
  );
  unawaited(HapticFeedback.lightImpact());
  toasts?.show(AppToastMessage.confirm(strings.eventMenuCopyInviteLinkCopied));
}
