import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/launch/installed_version.dart';
import 'whats_new_rule.dart';
import 'whats_new_seen_store.dart';

/// Whether What's new is due on this open, and what records it as seen,
/// for the life of the app.
class WhatsNewSeen {
  WhatsNewSeen({required WhatsNewSeenStore store, required bool due})
    : _store = store,
      _due = due;

  final WhatsNewSeenStore _store;
  bool _due;

  /// Whether the deck is still due on this open.
  bool get due => _due;

  /// Records [version] as seen, now: as the deck starts to rise, so a
  /// crash or a quick close can't bring it back, and when Settings opens
  /// it, so the next plain open doesn't show it again (Builds 4,
  /// Decided 9). Never waited on: the deck rises at once.
  void mark(String version) {
    _due = false;
    unawaited(
      _store.write(version).catchError((Object error) {
        debugPrint('What’s new could not be remembered as seen: $error');
      }),
    );
  }
}

/// Reads the memory and the installed version before the first frame, in
/// `main.dart`, and applies the rule: a new install remembers its own
/// version at once. When either can't be read, nothing is due this open.
Future<WhatsNewSeen> readWhatsNewAtStart({
  required bool firstOpen,
  required InstalledVersion installed,
  required WhatsNewSeenStore store,
  required String? cardsVersion,
}) async {
  try {
    final start = whatsNewStart(
      firstOpen: firstOpen,
      installed: await installed.read(),
      seen: firstOpen ? null : await store.read(),
      cardsVersion: cardsVersion,
    );
    final record = start.record;
    if (record != null) await store.write(record);
    return WhatsNewSeen(store: store, due: start.due);
  } on Object catch (error) {
    debugPrint('What’s new is off for this open: $error');
    return WhatsNewSeen(store: store, due: false);
  }
}
