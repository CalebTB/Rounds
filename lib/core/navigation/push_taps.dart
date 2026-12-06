import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session_lapse.dart';
import '../launch/brought_back.dart';
import '../pushes/push_providers.dart';
import '../pushes/push_target.dart';
import 'app_router.dart';
import 'route_gate.dart';

/// "Tapping a push opens what it is about": the push that opened the app
/// from closed, a push tapped while it was in the background, and the
/// in-app banner (Motion 9).
///
/// It opens the event page, or the Secret Santa, inside the Home tab, a
/// chat message's chat over it, or for a friend's birthday the Crew tab;
/// a new cost's Expense screen and a balance nudge's Settle up inside the
/// Home tab, and for a balance marked paid the Money tab
/// (`PushTarget.location`), once the tabs are open to the person
/// (`RouteGate.tabsOpen`): set up, and past Allow notifications. Until
/// then the tap waits, the latest one winning. A tap while nobody is
/// signed in is let go, and so is one waiting when they sign out.
class PushTapOpener {
  PushTapOpener({
    required RouteGate Function() gate,
    required void Function(String location) go,
  }) : _gate = gate,
       _go = go;

  final RouteGate Function() _gate;
  final void Function(String location) _go;
  PushTarget? _waiting;

  /// The push about [target] was tapped.
  void open(PushTarget target) {
    if (_gate().session != SessionState.signedIn) return;
    _waiting = target;
    _openWaiting();
  }

  /// The router's gate moved on: opens a waiting tap once the tabs are
  /// open, and lets it go if nobody is signed in now.
  void gateChanged() {
    if (_gate().session != SessionState.signedIn) {
      _waiting = null;
      return;
    }
    _openWaiting();
  }

  void _openWaiting() {
    final target = _waiting;
    if (target == null || !_gate().tabsOpen) return;
    _waiting = null;
    _go(target.location);
  }
}

/// The app's one [PushTapOpener], listening to the push service from the
/// app root.
///
/// The router moves only once the gate's change has reached it too: the
/// router hears the gate through a listener of its own, so a move in the
/// same turn could be redirected by a gate a change behind.
final pushTapsProvider = Provider<PushTapOpener>((ref) {
  final messages = ref.watch(pushMessagesProvider);
  var alive = true;
  final opener = PushTapOpener(
    gate: () => ref.read(routeGateProvider),
    go: (location) => ref.read(routerProvider).go(location),
  );
  void later(void Function() step) => scheduleMicrotask(() {
    if (alive) step();
  });
  ref.listen(routeGateProvider, (_, _) => later(opener.gateChanged));
  final taps = messages.taps.listen((target) {
    // A push tapped from outside brings the app back with no load-in.
    ref.read(broughtBackProvider).mark();
    later(() => opener.open(target));
  });
  ref.onDispose(() {
    alive = false;
    unawaited(taps.cancel());
  });
  unawaited(
    messages.openedApp().then((target) {
      if (target != null) later(() => opener.open(target));
    }, onError: (Object _) {}),
  );
  return opener;
});
