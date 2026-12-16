import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../launch/brought_back.dart';
import '../navigation/app_router.dart';
import '../navigation/app_routes.dart';
import '../navigation/route_gate.dart';

/// Whether this open is still a plain start on a group's Home, for the
/// after-Home gate, watched from the moment Home is built on a cold start
/// until its arrival has ended.
///
/// Plain means the person is past every setup place and Allow
/// notifications (`RouteGate.tabsOpen`), no push tap or link has brought
/// the app to the front (`BroughtBack`), and Home has stayed the screen on
/// top since the tabs opened. A push that opened the app from closed
/// moves it off Home without telling `BroughtBack`, so leaving Home once
/// is enough: coming back to it later in the same open shows nothing. So
/// do No connection and Update required, and a start inside a one-off's
/// tabs never lands on Home at all (Decided 6).
class PlainStartWatch {
  PlainStartWatch(this._ref)
    : _routes = _ref.read(routerProvider).routerDelegate {
    _routes.addListener(_check);
    _check();
  }

  final Ref _ref;
  final GoRouterDelegate _routes;
  bool _left = false;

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

  /// Whether the open is plain now.
  bool get plain {
    _check();
    return !_left &&
        _tabsOpen &&
        _onHome &&
        !_ref.read(broughtBackProvider).since(_anyTime);
  }

  void dispose() {
    if (!_left) _routes.removeListener(_check);
  }
}

/// Before any moment this open could have had.
final _anyTime = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
