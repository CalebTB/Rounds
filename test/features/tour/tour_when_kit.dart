import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:rounds/core/after_home/after_home_show.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/tour/tour_anchor.dart';
import 'package:rounds/features/tour/tour_memory.dart';
import 'package:rounds/features/tour/tour_offer.dart';
import 'package:rounds/features/tour/tour_providers.dart';
import 'package:rounds/features/tour/tour_runner.dart';
import 'package:rounds/features/tour/tour_stop.dart';

/// Opens nothing: records each door the offer was opened through,
/// standing in for Part C's window.
class FakeTourOfferOpener extends TourOfferOpener {
  FakeTourOfferOpener();

  final doors = <AfterHomeDoor>[];

  @override
  Future<bool> open(BuildContext context, AfterHomeDoor door) async {
    doors.add(door);
    return false;
  }
}

/// Plays nothing: records each start, standing in for Part B's tour.
class FakeTourRunner extends TourRunner {
  FakeTourRunner() : super(stops: const []);

  final starts = <TourStart>[];

  /// Whether the context each start was given was still mounted.
  final mounted = <bool>[];

  @override
  Future<void> start(BuildContext context, {required TourStart from}) async {
    starts.add(from);
    mounted.add(context.mounted);
  }
}

/// A sample stop, standing in for Part D's: it shows when [shows], on any
/// phone unless [onlyOn] names one.
TourStop sampleStop({
  String id = 'sample',
  bool shows = true,
  TargetPlatform? onlyOn,
}) => TourStop(
  id: id,
  feature: 'Sample',
  tab: AppRoutes.home,
  anchor: TourAnchorId.bell,
  title: (_) => 'A sample',
  line: (_) => 'A sample line.',
  showsWhen: (_) => shows,
  since: '1.6.0',
  onlyOn: onlyOn,
);

/// The tour's seams on fakes, the offer turned on as `main.dart` does
/// unless [on] is false, with one sample stop that shows unless [stops]
/// says otherwise.
List<Override> tourOn({
  required TourMemory memory,
  required FakeTourOfferOpener opener,
  FakeTourRunner? runner,
  List<TourStop>? stops,
  bool on = true,
}) => [
  if (on) tourOfferOnProvider.overrideWithValue(true),
  tourMemoryProvider.overrideWithValue(memory),
  tourOfferOpenerProvider.overrideWithValue(opener),
  tourRunnerProvider.overrideWithValue(runner ?? FakeTourRunner()),
  tourStopsProvider.overrideWithValue(stops ?? [sampleStop()]),
];
