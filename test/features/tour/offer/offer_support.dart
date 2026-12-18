import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/after_home/after_home_show.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/tour/offer/tour_offer_group.dart';
import 'package:rounds/features/tour/offer/tour_offer_window.dart';
import 'package:rounds/features/tour/tour_offer.dart';
import 'package:rounds/features/tour/tour_providers.dart';
import 'package:rounds/features/tour/tour_runner.dart';

import '../../../core/widgets/harness.dart';

/// Plays nothing: records each start, and whether the offer had gone by
/// then, standing in for Part B's tour.
class FakeTourRunner extends TourRunner {
  FakeTourRunner() : super(stops: const []);

  final starts = <TourStart>[];

  /// Whether the offer's window was still up when the tour started.
  final offerUpAtStart = <bool>[];

  @override
  Future<void> start(BuildContext context, {required TourStart from}) async {
    starts.add(from);
    offerUpAtStart.add(find.byType(TourOfferWindow).evaluate().isNotEmpty);
  }
}

/// What one opening of the offer gave back, once it has completed.
class OfferOpening {
  bool? showMe;
}

/// Pumps a page with an Open button that opens the offer through [door]
/// for the group [group], with [runner] for the tour, and taps it. With
/// [settle] it waits for the offer to come in.
Future<OfferOpening> openOffer(
  WidgetTester tester, {
  AfterHomeDoor door = AfterHomeDoor.afterSetup,
  String? group = 'The Usuals',
  FakeTourRunner? runner,
  double width = 390,
  double height = 844,
  double textScale = 1,
  bool reduceMotion = false,
  bool settle = true,
  TargetPlatform platform = TargetPlatform.iOS,
}) async {
  final opening = OfferOpening();
  await pumpComponent(
    tester,
    Builder(
      builder: (context) => Center(
        child: AppButton(
          label: 'Open',
          onPressed: () async => opening.showMe = await const TourOfferOpener()
              .open(context, door),
        ),
      ),
    ),
    width: width,
    height: height,
    textScale: textScale,
    reduceMotion: reduceMotion,
    inList: false,
    platform: platform,
    around: (page) => ProviderScope(
      overrides: [
        tourOfferGroupProvider.overrideWith((ref) async => group),
        tourRunnerProvider.overrideWithValue(runner ?? FakeTourRunner()),
      ],
      child: page,
    ),
  );
  await tester.tap(find.text('Open'));
  // The group's name lands first.
  await tester.pump();
  if (settle) await tester.pumpAndSettle();
  return opening;
}

/// Whether the offer is up.
Finder get offer => find.byType(TourOfferWindow);

/// The offer's window, the one panel shown (not the hidden one that sizes
/// it), or null while none is.
Rect? offerWindow(WidgetTester tester) {
  for (final element in find.byType(AppWindow).evaluate()) {
    if (element.findAncestorWidgetOfExactType<Visibility>()?.visible ?? true) {
      return tester.getRect(find.byWidget(element.widget));
    }
  }
  return null;
}

/// How far the blur's `bg` veil is in, 0 to 0.7.
double veilOf(WidgetTester tester) => tester
    .widget<ColoredBox>(
      find.descendant(
        of: find.byType(WindowBackdrop),
        matching: find.byType(ColoredBox),
      ),
    )
    .color
    .a;

/// The side inset of a window that is alone, with room to peek.
const double windowInset = WhatsNewAmounts.sideInset;
