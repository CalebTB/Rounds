import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'birthday_envelopes.dart';

/// Brings the birthday person's envelope up when the app lands on Home
/// other than by a plain start (bday-1, Builds 13): coming back to the
/// front, or a push tap or a link bringing it there, such as the card
/// push's tap (Part D's target is Home). The after-Home gate has the
/// plain start; this has every later landing.
///
/// Once owed, it waits for Home to be the screen on top with nothing over
/// it ([homeBare]), as it is when the app comes back to Home or a push
/// lands there, and brings up the envelopes then. Coming back to another
/// screen keeps it owed until Home is reached. `BirthdayEnvelopes`
/// remembers each envelope, so none comes up twice.
class BirthdayEnvelopeWatch {
  BirthdayEnvelopeWatch({
    required BirthdayEnvelopes envelopes,
    required Listenable routes,
    required Listenable broughtBack,
    required bool Function() homeBare,
    required BuildContext? Function() over,
  }) : _envelopes = envelopes,
       _routes = routes,
       _broughtBack = broughtBack,
       _homeBare = homeBare,
       _over = over {
    _life = AppLifecycleListener(onResume: _owe);
    _routes.addListener(_check);
    _broughtBack.addListener(_owe);
  }

  final BirthdayEnvelopes _envelopes;
  final Listenable _routes;
  final Listenable _broughtBack;

  /// Whether Home is the screen on top, with nothing over it.
  final bool Function() _homeBare;

  /// Where the envelope goes: the app's root navigator.
  final BuildContext? Function() _over;

  late final AppLifecycleListener _life;
  bool _owed = false;
  bool _gated = false;
  bool _disposed = false;

  /// Whether a landing on Home is waiting to bring the envelope up.
  bool get owed => _owed;

  /// The after-Home gate has this open's start: Home's card showing at
  /// that start doesn't owe an envelope, the gate decides.
  void gated() => _gated = true;

  /// Home's card on your birthday shows (`HomeYourCardCard`). With no
  /// after-Home gate in this open, as when the app started on another
  /// screen and Home came later, this is a landing on Home like any other.
  void homeCardShown() {
    if (!_gated) _owe();
  }

  void _owe() {
    if (_disposed) return;
    _owed = true;
    // After the frame, so a push tap's move to Home has been made.
    SchedulerBinding.instance
      ..addPostFrameCallback((_) => _check())
      ..scheduleFrame();
  }

  void _check() {
    if (_disposed || !_owed || _envelopes.showing || !_homeBare()) return;
    final context = _over();
    if (context == null || !context.mounted) return;
    _owed = false;
    unawaited(_envelopes.showDue(context));
  }

  void dispose() {
    _disposed = true;
    _life.dispose();
    _routes.removeListener(_check);
    _broughtBack.removeListener(_owe);
  }
}
