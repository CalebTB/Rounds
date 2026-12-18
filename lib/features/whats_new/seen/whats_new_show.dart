import 'package:flutter/widgets.dart';

import '../../../core/after_home/after_home_show.dart';
import '../whats_new_card.dart';
import '../whats_new_opener.dart';
import 'whats_new_seen.dart';

/// What's new, as a show of the after-Home gate: due when `main.dart` has
/// turned the preview on, the rule found it due at start, and the app has
/// cards. Shown, it records the release as seen as the deck starts to
/// rise, then opens the deck from its first window.
class WhatsNewShow implements AfterHomeShow {
  const WhatsNewShow({
    required bool on,
    required WhatsNewSeen seen,
    required WhatsNewRelease? release,
    required WhatsNewOpener opener,
  }) : _on = on,
       _seen = seen,
       _release = release,
       _opener = opener;

  /// Its place in the gate's line. The tour's offer (`tour-1`) takes a
  /// lower number, so it goes first (Decided 7).
  static const place = 20;

  final bool _on;
  final WhatsNewSeen _seen;
  final WhatsNewRelease? _release;
  final WhatsNewOpener _opener;

  @override
  int get order => place;

  @override
  Future<bool> isDue() async => _on && _seen.due && _release != null;

  /// At a cold start the deck is already there as the launch lifts; after
  /// setup it would rise, though What's new is never due there in practice
  /// (tour-1, Part G).
  @override
  Future<void> show(BuildContext context, AfterHomeDoor door) async {
    final release = _release;
    if (release == null) return;
    _seen.mark(release.version);
    await _opener.open(
      context,
      release,
      rise: door == AfterHomeDoor.afterSetup,
    );
  }
}
