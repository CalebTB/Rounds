import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/after_home/after_home_show.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/icons/app_icons.dart';
import 'package:rounds/features/tour/tour_anchor.dart';
import 'package:rounds/features/tour/tour_memory.dart';
import 'package:rounds/features/tour/tour_offer.dart';
import 'package:rounds/features/tour/tour_providers.dart';
import 'package:rounds/features/tour/tour_runner.dart';
import 'package:rounds/features/tour/tour_stop.dart';
import 'package:rounds/features/tour/tour_stops.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

/// The shape Part G agrees for the tour (tour-1, Part G; Done when 17,
/// shape only). Parts A to E fill it.
void main() {
  final strings = lookupAppLocalizations(const Locale('en'));

  TourStop stop(String id, {String title = 'A title', String line = 'A'}) =>
      TourStop(
        id: id,
        feature: 'Sample',
        tab: AppRoutes.home,
        anchor: TourAnchorId.bell,
        title: (_) => title,
        line: (_) => line,
        showsWhen: (_) => true,
        since: '1.6.0',
      );

  group('the limits', () {
    test('nine stops, titles of 30 and lines of 90 are inside them', () {
      final stops = [
        for (var i = 0; i < TourLimits.stops; i++)
          stop('s$i', title: 'x' * TourLimits.title, line: 'y' * 90),
      ];
      expect(overLimits(stops, strings), isEmpty);
    });

    test('a tenth stop, a long title and a long line are each named', () {
      final stops = [
        for (var i = 0; i < TourLimits.stops; i++) stop('s$i'),
        stop('long', title: 'x' * 31, line: 'y' * 91),
      ];
      expect(overLimits(stops, strings), [
        '10 stops, more than 9',
        'long: title over 30 characters',
        'long: line over 90 characters',
      ]);
    });

    test('the list starts empty until Part D fills it', () {
      expect(tourStops, isEmpty);
      expect(overLimits(tourStops, strings), isEmpty);
    });
  });

  group('TourAnchor', () {
    Future<TourAnchors> pump(WidgetTester tester, Widget child) async {
      final anchors = TourAnchors();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [tourAnchorsProvider.overrideWithValue(anchors)],
          child: Directionality(textDirection: TextDirection.ltr, child: child),
        ),
      );
      return anchors;
    }

    testWidgets('draws nothing of its own and says where its control is', (
      tester,
    ) async {
      const control = SizedBox(key: Key('bell'), width: 44, height: 44);
      final anchors = await pump(
        tester,
        const Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: EdgeInsets.only(left: 10, top: 20),
            child: TourAnchor(id: TourAnchorId.bell, child: control),
          ),
        ),
      );

      expect(
        tester.getRect(find.byType(TourAnchor)),
        tester.getRect(find.byKey(const Key('bell'))),
      );
      expect(
        anchors.placeOf(TourAnchorId.bell),
        const Rect.fromLTWH(10, 20, 44, 44),
      );
      expect(anchors.find(TourAnchorId.newEvent), isNull);
    });

    testWidgets('forgets its control once it is gone', (tester) async {
      final anchors = await pump(
        tester,
        const TourAnchor(id: TourAnchorId.bell, child: SizedBox()),
      );
      expect(anchors.find(TourAnchorId.bell), isNotNull);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [tourAnchorsProvider.overrideWithValue(anchors)],
          child: const SizedBox(),
        ),
      );
      expect(anchors.find(TourAnchorId.bell), isNull);
    });

    testWidgets('finds the one on show, not one on a tab kept behind', (
      tester,
    ) async {
      final anchors = await pump(
        tester,
        const Stack(
          children: [
            TickerMode(
              enabled: false,
              child: TourAnchor(
                id: TourAnchorId.bell,
                child: SizedBox(key: Key('behind')),
              ),
            ),
            TourAnchor(
              id: TourAnchorId.bell,
              child: SizedBox(key: Key('on show')),
            ),
          ],
        ),
      );
      final found = anchors.find(TourAnchorId.bell)!;
      expect(
        find.descendant(
          of: find.byWidget(found.widget),
          matching: find.byKey(const Key('on show')),
        ),
        findsOneWidget,
      );
    });
  });

  group('the memory', () {
    test('nothing, then due, then done, and forgotten on sign-out', () async {
      final memory = MemoryTourMemory();
      expect(await memory.state('sam'), TourOfferState.none);
      await memory.markDue('sam');
      expect(await memory.state('sam'), TourOfferState.due);
      await memory.markDone('sam');
      await memory.markDue('sam');
      expect(await memory.state('sam'), TourOfferState.done, reason: 'kept');
      expect(await memory.state('jordan'), TourOfferState.none);
      await memory.forget('sam');
      expect(await memory.state('sam'), TourOfferState.none);
    });
  });

  group('the seams', () {
    test('the offer is off until main.dart turns it on', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(tourOfferOnProvider), isFalse);
      expect(container.read(tourMemoryProvider), isA<MemoryTourMemory>());
      expect(container.read(tourRunnerProvider), isA<TourRunner>());
      expect(container.read(tourOfferOpenerProvider), isA<TourOfferOpener>());
    });

    test('the gate tells a show which door opened it', () {
      expect(AfterHomeDoor.values, [
        AfterHomeDoor.coldStart,
        AfterHomeDoor.afterSetup,
      ]);
    });

    test('the nine anchors of the pick', () {
      expect(TourAnchorId.values.map((id) => id.name), [
        'groupSelector',
        'bell',
        'newEvent',
        'homeReply',
        'tabEvents',
        'tabCrew',
        'crewChat',
        'crewCircles',
        'tabMoney',
      ]);
      expect(TourStart.values, [TourStart.offer, TourStart.settings]);
    });

    test('the frame\'s words are in the strings file', () {
      expect(strings.tourOfferOverline('Rounds'), 'New to Rounds');
      expect(strings.tourOfferTitle, 'Take the tour');
      expect(strings.tourOfferHeading, 'A quick look around');
      expect(
        strings.tourOfferLine('The Usuals'),
        'A few short stops show where things are in The Usuals. Skip any '
        'time, or take it later from Settings.',
      );
      expect(strings.tourOfferShowMe, 'Show me');
      expect(strings.tourOfferNotNow, 'Not now');
      expect(strings.tourSkip, 'Skip');
      expect(strings.tourNext, 'Next');
      expect(strings.tourDone, 'Done');
      expect(strings.tourTipOf(2, 9), 'Tip 2 of 9');
      expect(strings.settingsTour, 'Take the tour');
      expect(
        strings.settingsTourDetail('Rounds'),
        'A quick look around Rounds.',
      );
      expect(AppIcons.compass.assetPath, 'assets/icons/compass.svg');
    });
  });
}
