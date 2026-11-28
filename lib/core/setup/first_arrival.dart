import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';

/// The one-shot signal for Motion 23: the first Home after starting or
/// joining a group plays the arrival, and every later one doesn't.
///
/// A successful start or join arms it (`SetupGate.groupEntered`). The shell
/// peeks at it to slide its tab bar up; Home takes it, which clears it, and
/// plays the rest. A plain flag, not state: nothing redraws when it
/// changes, so it is safe to read and clear in `initState`.
class FirstArrival {
  bool _pending = false;

  /// Set by a successful start or join.
  void arm() => _pending = true;

  /// Whether the next Home is the first arrival. Doesn't clear it.
  bool get pending => _pending;

  /// Whether this Home is the first arrival, and clears it so it plays
  /// once.
  bool take() {
    final was = _pending;
    _pending = false;
    return was;
  }
}

/// A fresh signal for each person who signs in.
final firstArrivalProvider = Provider<FirstArrival>((ref) {
  ref.watch(currentPersonProvider.select((person) => person?.id));
  return FirstArrival();
});
