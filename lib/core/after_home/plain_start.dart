import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../launch/brought_back.dart';
import '../navigation/app_router.dart';
import '../navigation/app_routes.dart';
import '../navigation/route_gate.dart';
import 'after_home_show.dart';

/// Whether this open is still a plain start on a group's Home, for the
/// after-Home gate, watched from the moment Home is built on a cold start
/// until its first read is in, or on its first arrival after setup until
/// the toast has gone (tour-1, Builds 3).
///
/// Plain means the person is past every setup place and Allow
/// notifications (`RouteGate.tabsOpen`), no push tap or link has brought
/// the app to the front (`BroughtBack`), and Home has stayed the screen on
/// top since the tabs opened. A push that opened the app from closed
/// moves it off Home without telling `BroughtBack`, so leaving Home once
/// is enough: coming back to it later in the same open shows nothing. So
/// do No connection and Update required, and a start inside a one-off's
/// tabs never lands on Home at all (Decided 6).
///
/// Through the after-setup door only a push or a link since the watch
/// began counts: an invite link that brought the app up to join the
/// group is how that Home was reached, and still owes the offer.
class PlainStartWatch {
  PlainStartWatch(this._ref)
    : _routes = _ref.read(routerProvider).routerDelegate,
      _broughtBack = _ref.read(broughtBackProvider) {
    _routes.addListener(_check);
    _broughtBack.addListener(_brought);
    _check();
  }

  final Ref _ref;
  final GoRouterDelegate _routes;
  final BroughtBack _broughtBack;
  bool _left = false;

  /// Whether a push or a link brought the app to the front since the
  /// watch began.
  bool _broughtSince = false;

  void _brought() => _broughtSince = true;

  bool get _tabsOpen => _ref.read(routeGateProvider).tabsOpen;

  /// The screen on top, as the launch cover reads it.
  bool get _onHome {
    final landed = _routes.currentConfiguration;
    return landed.isNotEmpty && landed.last.matchedLocation == AppRoutes.home;
  }

  void _check() {
    if (_left || !_tabsOpen || _onHome) return;
    _left = true;
    _routes.removeListener(_check);
  }

  /// Whether the open is plain now, through [door].
  bool plain(AfterHomeDoor door) {
    _check();
    final brought = switch (door) {
      AfterHomeDoor.coldStart => _broughtBack.since(_anyTime),
      AfterHomeDoor.afterSetup => _broughtSince,
    };
    return !_left && _tabsOpen && _onHome && !brought;
  }

  void dispose() {
    if (!_left) _routes.removeListener(_check);
    _broughtBack.removeListener(_brought);
  }
}

/// Before any moment this open could have had.
final _anyTime = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
