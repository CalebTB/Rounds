import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../clock/clock.dart';
import '../clock/clock_provider.dart';

/// When a push tap or a link last brought the app to the front. Motion 26
/// · Quick load-in doesn't play then: the screen it opens shows straight
/// away (Dec 5).
///
/// It tells its listeners too, so a tap that lands while the load-in is
/// already opening still turns it into the plain crossfade.
class BroughtBack extends ChangeNotifier {
  BroughtBack(this._clock);

  final Clock _clock;
  DateTime? _at;

  /// A push was tapped, or a link opened the app.
  void mark() {
    _at = _clock.now();
    notifyListeners();
  }

  /// Whether one did at or after [moment].
  bool since(DateTime moment) {
    final at = _at;
    return at != null && !at.isBefore(moment);
  }
}

final broughtBackProvider = Provider<BroughtBack>((ref) {
  final broughtBack = BroughtBack(ref.watch(clockProvider));
  ref.onDispose(broughtBack.dispose);
  return broughtBack;
});
