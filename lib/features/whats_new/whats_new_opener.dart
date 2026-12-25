import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'deck/whats_new_deck.dart';
import 'whats_new_card.dart';

/// Opens the What's new deck over what is on screen: from the after-Home
/// gate, already up as the launch opens onto Home, or from the Settings
/// row.
///
/// Read through `whatsNewOpenerProvider`, so the gate's and Settings'
/// tests can put a fake in its place.
class WhatsNewOpener {
  const WhatsNewOpener();

  /// Shows [release]'s deck from its first window, playing Motion 46, and
  /// completes once it has closed. [fromSettings] is true when the
  /// Settings row opened it: the same open plays, over Settings, and focus
  /// goes back to the row on close.
  ///
  /// From the gate it is simply there, blur and all, with nothing rising:
  /// the gate calls this while the launch still covers Home, so the deck
  /// is ready to read as the launch opens, with Home arriving under the
  /// blur (Caleb, Dec 16, in place of Decided 8's beat and Motion 46's
  /// rise).
  /// From Settings it rises as Motion 46 draws. [rise] makes it rise
  /// without being from Settings, as the gate's after-setup door would
  /// (tour-1, Part G). Recording the release as seen is the caller's.
  Future<void> open(
    BuildContext context,
    WhatsNewRelease release, {
    bool fromSettings = false,
    bool rise = false,
  }) async {
    await showAppWindow<void>(
      context: context,
      label: AppLocalizations.of(context).whatsNewTitle,
      rise: fromSettings || rise,
      builder: (context) => WhatsNewDeck(
        release: release,
        onClose: () {
          if (ModalRoute.of(context)?.isCurrent ?? false) {
            Navigator.of(context).pop();
          }
        },
      ),
    );
    if (!fromSettings || !context.mounted) return;
    // The row is heard again from the frame after the deck has gone.
    await WidgetsBinding.instance.endOfFrame;
    if (context.mounted) {
      context.findRenderObject()?.sendSemanticsEvent(
        const FocusSemanticEvent(),
      );
    }
  }
}
