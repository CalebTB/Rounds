import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/generated/app_localizations.dart';
import 'memory/tour_offer_rule.dart';
import 'run/tour_player.dart';
import 'run/tour_route.dart';
import 'run/tour_stage.dart';
import 'tour_anchor.dart';
import 'tour_stop.dart';

/// What started the tour.
enum TourStart {
  /// Show me, on the offer.
  offer,

  /// The Take the tour row in Settings.
  settings,
}

/// Plays the tour: dims the screen and walks the stops that show, from the
/// first (tour-1, Builds 10). Read through `tourRunnerProvider`, so the
/// offer's and Settings' tests can put a fake in its place.
class TourRunner {
  const TourRunner({required this.stops, this.stageOf = ShellTourStage.of});

  /// Every stop, in order: `tourStopsProvider`'s, or a test's own.
  final List<TourStop> stops;

  /// The tabs the tour walks, read from the context it starts from.
  final TourStageOf stageOf;

  /// Plays the tour over [context]'s app from its first stop, and
  /// completes once it has ended: on Skip, Done, Android's back gesture,
  /// or with no stop to show.
  ///
  /// [context] needs only to be mounted at the call, inside the tabs: the
  /// Home screen, or the navigator of the tab Settings was opened in. The
  /// stops that show are counted now, from each one's `showsWhen` and the
  /// kind of phone; with none, nothing shows.
  Future<void> start(BuildContext context, {required TourStart from}) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final shown = stopsThatShow(stops, container.read);
    assert(() {
      final over = overLimits(shown, AppLocalizations.of(context));
      if (over.isNotEmpty) {
        throw FlutterError('The tour breaks its limits: $over');
      }
      return true;
    }());
    if (shown.isEmpty) return;
    final anchors = container.read(tourAnchorsProvider);
    final stage = stageOf(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    final ends = _Ends();
    final ended = Completer<void>();
    late final TourRoute route;
    route = TourRoute(
      onBack: ends.fire,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      builder: (_) => TourPlayer(
        stops: shown,
        anchors: anchors,
        stage: stage,
        from: from,
        ends: ends,
        onEnd: () {
          final on = route.navigator;
          if (on != null && route.isActive) {
            route.isCurrent ? on.pop() : on.removeRoute(route);
          }
          if (!ended.isCompleted) ended.complete();
        },
      ),
    );
    // Done once the tour has ended, or once its route has gone some other
    // way, as when the app signs out under it.
    await Future.any([navigator.push(route), ended.future]);
    ends.dispose();
  }
}

/// Android's back gesture, passed from the route to the tour.
class _Ends extends ChangeNotifier {
  void fire() => notifyListeners();
}
