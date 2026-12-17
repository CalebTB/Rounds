import 'package:flutter/widgets.dart';

import 'after_home_show.dart';

/// The one place that decides what, if anything, shows once Home has
/// arrived (whats-new-1, Builds 3).
///
/// It opens on a plain cold start once the tabs are open and Home's
/// first read is in, while Motion 25 · Starting up still covers Home,
/// when no push or link opened the app, then shows at most one of its
/// [shows]: the first due, by `AfterHomeShow.order`. Home tells it
/// ([arrived]) then, so what shows is already there as the launch opens
/// (Caleb, Dec 16), and only a cold start that lands on a group's Home
/// reaches it; [plainStart] then says whether that start is still plain:
/// the tabs open, Home on top, and no push or link having brought the app
/// to the front.
///
/// It opens once per open of the app, so coming back from the background
/// never shows anything. A show's own motion is its own: What's new is
/// simply there, with nothing rising.
class AfterHomeGate {
  AfterHomeGate(List<AfterHomeShow> shows, {bool Function()? plainStart})
    : shows = List.unmodifiable(
        [...shows]..sort((a, b) => a.order.compareTo(b.order)),
      ),
      _plainStart = plainStart ?? _always;

  /// The shows in line, lowest `order` first.
  final List<AfterHomeShow> shows;

  final bool Function() _plainStart;
  bool _taken = false;

  static bool _always() => true;

  /// Home's first read is in under the launch: told once per open by
  /// Home. Shows the
  /// first show that is due, if the start is still plain, and completes
  /// with it once it has closed; null when nothing showed. Any later call
  /// shows nothing.
  Future<AfterHomeShow?> arrived(BuildContext context) async {
    if (_taken) return null;
    _taken = true;
    if (!_plainStart()) return null;
    final show = await _firstDue();
    if (show == null || !context.mounted || !_plainStart()) return null;
    await show.show(context, AfterHomeDoor.coldStart);
    return show;
  }

  Future<AfterHomeShow?> _firstDue() async {
    for (final show in shows) {
      if (await show.isDue().catchError((Object _) => false)) return show;
    }
    return null;
  }
}
