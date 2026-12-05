import 'package:flutter/foundation.dart';

/// The one-shot signal for Motion 1: the launch cover arms it on a first
/// open that lands on Welcome, and Welcome takes it and plays the intro.
///
/// A listenable flag rather than provider state: Welcome is already under
/// the cover when the first open is known, so it listens, and taking it in
/// `initState` or a listener changes no provider while the tree builds.
class WelcomeIntroSignal extends ChangeNotifier {
  bool _pending = false;

  /// Set by the launch cover on a first open that shows Welcome.
  void arm() {
    _pending = true;
    notifyListeners();
  }

  /// Whether Welcome should play the intro now, and clears it so it plays
  /// once.
  bool take() {
    final was = _pending;
    _pending = false;
    return was;
  }
}
