import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'deck/whats_new_deck.dart';
import 'whats_new_card.dart';

/// Opens the What's new deck over what is on screen: from the after-Home
/// gate, a beat after Home's arrival, or from the Settings row.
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
  /// From the gate, Motion 46 starts with its beat: the deck waits
  /// `duration-base` after Home's arrival has ended before Home blurs
  /// (Decided 8), so the gate calls this as soon as Home has arrived. From
  /// Settings it opens at once, without the beat. Recording the release
  /// as seen is the caller's.
  Future<void> open(
    BuildContext context,
    WhatsNewRelease release, {
    bool fromSettings = false,
  }) async {
    if (!fromSettings) {
      await Future<void>.delayed(AppDurations.durationBase);
      if (!context.mounted) return;
    }
    await showAppWindow<void>(
      context: context,
      label: AppLocalizations.of(context).whatsNewTitle,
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
