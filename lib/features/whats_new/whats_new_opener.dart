import 'package:flutter/widgets.dart';

import 'whats_new_card.dart';

/// Opens the What's new deck over what is on screen: from the after-Home
/// gate, a beat after Home's arrival, or from the Settings row.
///
/// Read through `whatsNewOpenerProvider`, so the gate's and Settings'
/// tests can put a fake in its place. Part B fills [open].
class WhatsNewOpener {
  const WhatsNewOpener();

  /// Shows [release]'s deck from its first window, playing Motion 46, and
  /// completes once it has closed. [fromSettings] is true when the
  /// Settings row opened it: the same open plays, over Settings, and focus
  /// goes back to the row on close.
  Future<void> open(
    BuildContext context,
    WhatsNewRelease release, {
    bool fromSettings = false,
  }) async {}
}
