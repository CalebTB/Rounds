import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/maps/maps_app.dart';
import '../../core/maps/maps_opener.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// What iPhone's maps chooser can pick: a maps app, or Copy address.
sealed class _MapsPick {
  const _MapsPick();
}

class _OpenIn extends _MapsPick {
  const _OpenIn(this.app);

  final MapsApp app;
}

class _Copy extends _MapsPick {
  const _Copy();
}

/// Opens the event's [address] in the phone's maps apps (screen build
/// notes, set 3; decision 7), from the place line or Directions:
/// [directions] asks the app picked for directions there, rather than the
/// place.
///
/// - Android shows its own chooser of the maps apps installed
///   (`MapsOpener.openInChooser`).
/// - iPhone has none, so it gets its own action sheet listing the maps
///   apps it finds installed, Apple Maps, Google Maps and Waze in that
///   order, then Copy address, and Cancel apart.
///
/// When nothing opens it, as on a phone with no maps app at all, the
/// address goes on the clipboard and a toast says so.
Future<void> openAddress(
  BuildContext context, {
  required MapsOpener maps,
  required String address,
  required bool directions,
}) async {
  final strings = AppLocalizations.of(context);
  final toasts = ToastHost.maybeOf(context);
  Future<void> copyBecauseNothingOpened() async {
    await Clipboard.setData(ClipboardData(text: address));
    toasts?.show(AppToastMessage.confirm(strings.eventMapsFailed));
  }

  if (maps.hasSystemChooser) {
    if (!await maps.openInChooser(address)) await copyBecauseNothingOpened();
    return;
  }
  final apps = await maps.installedApps();
  if (!context.mounted) return;
  final picked = await showPhoneActionSheet<_MapsPick>(
    context,
    title: address,
    choices: [
      for (final app in apps)
        (label: _appName(strings, app), value: _OpenIn(app)),
      (label: strings.eventMapsCopyAddress, value: const _Copy()),
    ],
    cancelLabel: strings.eventMapsCancel,
  );
  switch (picked) {
    case _OpenIn(:final app):
      final opened = await maps.openIn(app, address, directions: directions);
      if (!opened) await copyBecauseNothingOpened();
    case _Copy():
      await copyAddress(address, toasts: toasts, strings: strings);
    case null:
      return;
  }
}

/// Puts [address] on the phone's clipboard and says so: Copy address in
/// iPhone's chooser, and a long press on the address on either phone.
Future<void> copyAddress(
  String address, {
  required ToastController? toasts,
  required AppLocalizations strings,
}) async {
  await Clipboard.setData(ClipboardData(text: address));
  await HapticFeedback.lightImpact();
  toasts?.show(AppToastMessage.confirm(strings.eventAddressCopied));
}

String _appName(AppLocalizations strings, MapsApp app) => switch (app) {
  MapsApp.appleMaps => strings.eventMapsAppleMaps,
  MapsApp.googleMaps => strings.eventMapsGoogleMaps,
  MapsApp.waze => strings.eventMapsWaze,
};
