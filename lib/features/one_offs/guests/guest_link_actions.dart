import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/links/event_links.dart';
import '../../../core/share/share_providers.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../one_offs_providers.dart';

/// What the host does with their event's guest link (Sprint 17,
/// V2OneOffHostGuests): copy it, share it through the phone's own share
/// sheet, and make a new one, which ends the old. [context] is the
/// screen's, whose toasts say how it went.
class GuestLinkActions {
  GuestLinkActions(this.context, {required this.eventId})
    : _container = ProviderScope.containerOf(context, listen: false);

  final BuildContext context;
  final String eventId;

  /// The app's own, which outlives the screen while a call is out.
  final ProviderContainer _container;

  AppLocalizations get _strings => AppLocalizations.of(context);

  /// Puts [code]'s whole link on the clipboard, with a light haptic and a
  /// toast.
  Future<void> copy(String code) async {
    final toasts = ToastHost.maybeOf(context);
    final copied = _strings.guestLinkCopied;
    await Clipboard.setData(
      ClipboardData(text: EventLinks.build(code).toString()),
    );
    unawaited(HapticFeedback.lightImpact());
    toasts?.show(AppToastMessage.confirm(copied));
  }

  /// Opens the phone's share sheet with [code]'s link and the event's
  /// [title], pointed at [origin] on an iPad.
  Future<void> share(String code, {required String title, Rect? origin}) {
    final link = EventLinks.build(code).toString();
    return _container
        .read(shareSheetProvider)
        .shareText(_strings.oneOffShareMessage(title, link), origin: origin)
        .catchError((Object _) {});
  }

  /// Asks first, in the app's usual sheet, then ends the live link and
  /// makes a new one. The card shows the new link once it lands; a failure
  /// says so in a toast with Retry.
  Future<void> makeNew() async {
    final strings = _strings;
    final toasts = ToastHost.maybeOf(context);
    final made = await showAppConfirmSheet<bool>(
      context,
      title: strings.guestLinkNewTitle,
      message: strings.guestLinkNewMessage,
      confirmLabel: strings.guestLinkNewConfirm,
      cancelLabel: strings.guestLinkNewCancel,
      workingLabel: strings.guestLinkNewWorking,
      onConfirm: _replace,
    );
    if (made == null) return;
    if (made) {
      toasts?.show(AppToastMessage.confirm(strings.guestLinkNewMade));
    } else {
      toasts?.show(
        AppToastMessage.problem(
          strings.guestLinkNewFailed,
          onRetry: () => unawaited(_replaceAndSay(strings, toasts)),
        ),
      );
    }
  }

  Future<bool> _replace() async {
    try {
      await _container
          .read(oneOffsRepositoryProvider)
          .replaceEventLink(eventId)
          .timeout(LoadingTiming.giveUpAfter);
    } catch (_) {
      return false;
    }
    _container.invalidate(eventLinkProvider(eventId));
    return true;
  }

  Future<void> _replaceAndSay(
    AppLocalizations strings,
    ToastController? toasts,
  ) async {
    final made = await _replace();
    toasts?.show(
      made
          ? AppToastMessage.confirm(strings.guestLinkNewMade)
          : AppToastMessage.problem(
              strings.guestLinkNewFailed,
              onRetry: () => unawaited(_replaceAndSay(strings, toasts)),
            ),
    );
  }
}
