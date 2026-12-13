import 'dart:async';

import 'package:flutter_riverpod/misc.dart';

import '../../core/links/event_links.dart';
import '../../core/share/share_providers.dart';
import '../../core/theme/timing.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'one_offs_providers.dart';

/// Reads a provider: `ref.read`, or a container's `read` once the form
/// that asked is gone.
typedef OneOffLinkReader = T Function<T>(ProviderListenable<T> provider);

/// Opens the phone's own share sheet with the one-off's guest link (Sprint
/// 17, V2CreateOneOff's "Create and share the link"): "You're invited to
/// Sam's 30th. Answer here: <link>". Completes once the sheet closes:
/// true, or false when the link couldn't be read or the sheet didn't open.
Future<bool> shareOneOffLink(
  OneOffLinkReader read, {
  required String eventId,
  required String title,
  required AppLocalizations strings,
}) async {
  try {
    final code = await read(
      oneOffsRepositoryProvider,
    ).eventLink(eventId).timeout(LoadingTiming.giveUpAfter);
    final link = EventLinks.build(code).toString();
    await read(
      shareSheetProvider,
    ).shareText(strings.oneOffShareMessage(title, link));
    return true;
  } catch (_) {
    return false;
  }
}

/// When the link didn't go out: a problem toast on [toasts] saying the link
/// is on the Guests tab, with Retry to share it again.
void sayOneOffLinkNotShared(
  OneOffLinkReader read,
  ToastController? toasts, {
  required String eventId,
  required String title,
  required AppLocalizations strings,
}) {
  Future<void> again() async {
    final shared = await shareOneOffLink(
      read,
      eventId: eventId,
      title: title,
      strings: strings,
    );
    if (!shared) {
      sayOneOffLinkNotShared(
        read,
        toasts,
        eventId: eventId,
        title: title,
        strings: strings,
      );
    }
  }

  toasts?.show(
    AppToastMessage.problem(
      strings.oneOffShareFailed,
      onRetry: () => unawaited(again()),
    ),
  );
}
