import 'package:flutter/widgets.dart';

import 'after_home_show.dart';

/// The one place that decides what, if anything, shows once Home has
/// arrived (whats-new-1, Builds 3; tour-1, Builds 3).
///
/// It has two doors, and opens at most one of them per open of the app,
/// showing at most one of its [shows]: the first due, by
/// `AfterHomeShow.order`.
///
/// - **A plain cold start** ([arrived]): once the tabs are open and
///   Home's first read is in, while Motion 25 · Starting up still covers
///   Home, so what shows is already there as the launch opens (Caleb,
///   Dec 16). Only a cold start that lands on a group's Home reaches it.
/// - **The first arrival after setup** ([settled]): Home's first arrival
///   after starting or joining a group (Motion 23), once its "You're in"
///   toast has gone and a beat has passed (Motion 47). Home tells it when.
///
/// [plain] then says whether the open is still plain through that door:
/// the tabs open, Home on top, and no push or link having brought the app
/// to the front (since the start, or since Home's arrival after setup).
/// After setup nothing may be open over Home either, such as a sheet.
/// Each show is told which door opened, so it knows whether to rise.
///
/// Coming back from the background never shows anything. The gate is
/// made fresh for each person who signs in (`afterHomeGateProvider`).
class AfterHomeGate {
  AfterHomeGate(
    List<AfterHomeShow> shows, {
    bool Function(AfterHomeDoor door)? plain,
  }) : shows = List.unmodifiable(
         [...shows]..sort((a, b) => a.order.compareTo(b.order)),
       ),
       _plain = plain ?? _always;

  /// The shows in line, lowest `order` first.
  final List<AfterHomeShow> shows;

  final bool Function(AfterHomeDoor door) _plain;
  bool _taken = false;

  static bool _always(AfterHomeDoor _) => true;

  /// Home's first read is in under the launch, on a cold start: told once
  /// per open by Home. Shows the first show that is due, if the start is
  /// still plain, and completes with it once it has closed; null when
  /// nothing showed. Any later call, through either door, shows nothing.
  Future<AfterHomeShow?> arrived(BuildContext context) =>
      _open(context, AfterHomeDoor.coldStart);

  /// Home's first arrival after setup has played, its toast has gone and
  /// a beat has passed: told once by that Home. As [arrived], through the
  /// after-setup door.
  Future<AfterHomeShow?> settled(BuildContext context) =>
      _open(context, AfterHomeDoor.afterSetup);

  Future<AfterHomeShow?> _open(BuildContext context, AfterHomeDoor door) async {
    if (_taken) return null;
    _taken = true;
    if (!_clear(context, door)) return null;
    final show = await _firstDue();
    if (show == null || !context.mounted || !_clear(context, door)) {
      return null;
    }
    await show.show(context, door);
    return show;
  }

  /// Whether [door] may open over Home now: the open is plain and, after
  /// setup, nothing such as a sheet or a dialog has been put over Home
  /// since it arrived (at a cold start the launch still covers it, and
  /// nothing else can be up).
  bool _clear(BuildContext context, AfterHomeDoor door) =>
      _plain(door) && (door == AfterHomeDoor.coldStart || _bare(context));

  /// Whether nothing is open over [context]'s screen: neither its own
  /// navigator nor the app's root one has anything to go back from.
  static bool _bare(BuildContext context) =>
      !Navigator.of(context).canPop() &&
      !Navigator.of(context, rootNavigator: true).canPop();

  Future<AfterHomeShow?> _firstDue() async {
    for (final show in shows) {
      if (await show.isDue().catchError((Object _) => false)) return show;
    }
    return null;
  }
}
