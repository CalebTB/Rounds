import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/links/invite_links.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';

/// Copy invite link on an event's More menu (MvpEventMenu; Sprint 13): puts
/// the group's live invite link on the phone's clipboard, with a light
/// haptic and a toast, as the app's other copy actions do. An event has no
/// link of its own (decision 7), so it is the group's: the one Invite to
/// group shows, asked for fresh, so a code that ran out is replaced.
///
/// When the invite can't be had, or takes past `LoadingTiming.giveUpAfter`,
/// a problem toast says so and its Retry asks again. [context] is the
/// screen under the menu, read before the menu closes.
Future<void> copyGroupInviteLink(BuildContext context) {
  // The app's own container, the words and the toasts, which outlive the
  // sheet.
  return _copy(
    ProviderScope.containerOf(context, listen: false),
    AppLocalizations.of(context),
    ToastHost.maybeOf(context),
  );
}

Future<void> _copy(
  ProviderContainer container,
  AppLocalizations strings,
  ToastController? toasts,
) async {
  void failed() => toasts?.show(
    AppToastMessage.problem(
      strings.eventMenuCopyInviteLinkFailed,
      onRetry: () => unawaited(_copy(container, strings, toasts)),
    ),
  );
  final groupId = container.read(currentGroupIdProvider);
  if (groupId == null) return failed();
  final invite = groupInviteProvider(groupId);
  // Held open while it loads, so it isn't thrown away half way.
  final held = container.listen(invite, (_, _) {});
  String? code;
  try {
    code =
        (await container.read(invite.future).timeout(LoadingTiming.giveUpAfter))
            .code;
  } catch (_) {
    code = null;
  } finally {
    held.close();
  }
  if (code == null) {
    // Retry asks again, not for a failure kept for someone still watching.
    container.invalidate(invite);
    return failed();
  }
  await Clipboard.setData(
    ClipboardData(text: InviteLinks.build(code).toString()),
  );
  unawaited(HapticFeedback.lightImpact());
  toasts?.show(AppToastMessage.confirm(strings.eventMenuCopyInviteLinkCopied));
}
