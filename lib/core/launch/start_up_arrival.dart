import 'package:flutter/foundation.dart';

/// The signal between the launch cover and Home for Motion 25 · Starting
/// up (Dec 5), for one cold start.
///
/// The cover arms it as it starts spinning, before any screen under it is
/// built. Home and the shell's tab bar, built under the spinning cover,
/// take its [cue] and hold their arrival until it turns true, when the
/// overlap starts to open; then Home's top bar and title fade in, its
/// cards rise one by one and the tab bar slides up (Motion 23's pieces).
///
/// Home tells it when its first read has landed ([homeReady]), which is
/// what the cover's spin waits for when the start lands on Home.
class StartUpArrival {
  final ValueNotifier<bool> _go = ValueNotifier(false);
  final ValueNotifier<bool> _homeReady = ValueNotifier(false);
  bool _armed = false;

  /// Set by the cover as it starts spinning.
  void arm() => _armed = true;

  /// What Home and the tab bar wait on while armed: true once the
  /// overlap opens. Null when no start-up arrival is due, so they show as
  /// usual.
  ValueListenable<bool>? get cue => _armed ? _go : null;

  /// The overlap is opening: everything holding on [cue] plays, and no
  /// later screen holds.
  void go() {
    _armed = false;
    _go.value = true;
  }

  /// Whether Home's first read has landed, with content or not.
  ValueListenable<bool> get home => _homeReady;

  /// Called by Home once its first read has landed.
  void homeReady() => _homeReady.value = true;

  void dispose() {
    _go.dispose();
    _homeReady.dispose();
  }
}
