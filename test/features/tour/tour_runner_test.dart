import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/tip/tip_bubble.dart';
import 'package:rounds/core/widgets/tip/tip_dim.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/tour/tour_anchor.dart';
import 'package:rounds/features/tour/tour_runner.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import 'tour_sample.dart';

/// The tour on Part B's sample stops (tour-1, Done when 8 to 13 for stops;
/// the nine boards' goldens come at the join).
void main() {
  final strings = lookupAppLocalizations(const Locale('en'));

  Finder bubble() => find.byType(TipBubble);
  Rect bubbleRect(WidgetTester tester) => tester.getRect(
    find.descendant(of: bubble(), matching: find.byType(DecoratedBox)).first,
  );
  TipStep shown(WidgetTester tester) => tester.widget<TipBubble>(bubble()).step;

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.text(strings.tourNext).hitTestable());
    await tester.pumpAndSettle();
  }

  testWidgets('counts only the stops that show, and starts on the first', (
    tester,
  ) async {
    final world = await pumpSample(tester);
    await startSample(tester, world);
    final step = shown(tester);
    // hidden doesn't show and elsewhere is for another phone: six of eight.
    expect(step.count, 6);
    expect(step.index, 0);
    expect(step.title, 'Title groups');
    expect(find.text('Title groups').hitTestable(), findsOneWidget);
    expect(find.text(strings.tourSkip).hitTestable(), findsOneWidget);
  });

  testWidgets('a top bar stop: the spot 4 round the control, the tip 18 '
      'below with its pointer at the control (V2TourStopGroups)', (
    tester,
  ) async {
    final world = await pumpSample(tester);
    await startSample(tester, world);
    final control = world.anchors.placeOf(TourAnchorId.groupSelector)!;
    expect(control, const Rect.fromLTWH(16, 54, 174, 44));
    final spot = shown(tester).spot;
    expect(spot.outerRect, const Rect.fromLTWH(12, 50, 182, 52));
    expect(spot.tlRadiusX, 26, reason: 'a pill');
    final tip = bubbleRect(tester);
    // 18 from the spot's edge. The board's tip sits at 116 under every
    // top bar stop; this spot is 4 taller than New event's, so its tip is
    // 4 lower (part note, B3).
    expect(tip.top, spot.bottom + 18);
    expect(tip.top, 120);
    expect(tip.left, 16);
    expect(tip.right, 374);
    final pointer = tester.widget<TipBubble>(bubble()).pointerLeft;
    expect(tip.left + pointer + TourAmounts.pointerSize / 2, control.center.dx);
  });

  testWidgets('Next glides the spot to New event on the same screen, then '
      'the tip rises beside it (Motion 48)', (tester) async {
    final world = await pumpSample(tester);
    await startSample(tester, world);
    await tester.tap(find.text(strings.tourNext).hitTestable());
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 2);
    // Part way: the tip has gone and the spot is between the two.
    expect(
      tester
          .widget<Opacity>(
            find.ancestor(of: bubble(), matching: find.byType(Opacity)).first,
          )
          .opacity,
      0,
    );
    await tester.pumpAndSettle();
    final step = shown(tester);
    expect(step.title, 'Title new');
    expect(step.spot.outerRect, const Rect.fromLTWH(290, 54, 44, 44));
    expect(step.spot.tlRadiusX, 22, reason: 'a round control gets a circle');
    expect(bubbleRect(tester).top, 116);
    expect(world.stage.opened, isEmpty);
  });

  testWidgets('a stop whose control is not on screen is skipped, and the '
      'dots drop by one', (tester) async {
    final world = await pumpSample(tester);
    await startSample(tester, world);
    await next(tester);
    expect(shown(tester).count, 6);
    await next(tester);
    final step = shown(tester);
    expect(step.title, 'Title reply', reason: 'bell is not on screen');
    expect(step.index, 2);
    expect(step.count, 5);
    expect(step.label, strings.tourTipOf(3, 5));
  });

  testWidgets('a low stop has its tip above, 18 from the spot '
      '(V2TourStopLow)', (tester) async {
    final world = await pumpSample(tester);
    await startSample(tester, world);
    await next(tester);
    await next(tester);
    final spot = shown(tester).spot.outerRect;
    expect(spot, const Rect.fromLTWH(24, 511, 342, 52));
    expect(shown(tester).spot.tlRadiusX, 20);
    expect(bubbleRect(tester).bottom, 493);
  });

  testWidgets('the tour switches tabs itself, scrolls a control into view, '
      'and the last stop has Done and no Skip', (tester) async {
    final world = await pumpSample(tester);
    await startSample(tester, world);
    for (var i = 0; i < 3; i++) {
      await next(tester);
    }
    expect(shown(tester).title, 'Title crew');
    expect(world.stage.opened, [AppRoutes.crew]);
    // A tab bar item: the spot is radius-md, the tip above it.
    expect(shown(tester).spot.tlRadiusX, AppRadii.radiusMd);
    expect(bubbleRect(tester).bottom, shown(tester).spot.top - 18);

    // Built, but below the end of the list on show.
    expect(
      world.anchors.placeOf(TourAnchorId.crewCircles)!.bottom,
      greaterThan(844 - 34 - 49),
    );
    await next(tester);
    final step = shown(tester);
    expect(step.title, 'Title circles');
    expect(step.last, isTrue);
    final circles = world.anchors.placeOf(TourAnchorId.crewCircles)!;
    expect(circles.bottom, lessThanOrEqualTo(844 - 34 - 49));
    expect(step.control, circles);
    expect(find.text(strings.tourSkip).hitTestable(), findsNothing);
    expect(find.text(strings.tourDone).hitTestable(), findsOneWidget);

    var ended = false;
    world.run!.then((_) => ended = true);
    await tester.tap(find.text(strings.tourDone).hitTestable());
    await tester.pumpAndSettle();
    expect(bubble(), findsNothing);
    expect(ended, isTrue);
    // It ends where it is.
    expect(world.stage.currentTab, AppRoutes.crew);
  });

  testWidgets('dark draws the bubble in the lifted plum and the ring in '
      "dark's coral", (tester) async {
    final world = await pumpSample(tester, dark: true);
    await startSample(tester, world);
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: bubble(), matching: find.byType(DecoratedBox)).first,
    );
    expect((box.decoration as BoxDecoration).color, AppColors.dark.raised);
    final ring = tester.widget<CustomPaint>(_ring()).painter! as TipRingPainter;
    expect(ring.coral, AppColors.dark.coral);
    final dim = tester.widget<CustomPaint>(_dim()).painter! as TipDimPainter;
    expect(dim.scrim, AppColors.dark.scrim);
  });

  testWidgets('taps on the dim and on the clear spot do nothing', (
    tester,
  ) async {
    final world = await pumpSample(tester);
    await startSample(tester, world);
    await tester.tapAt(const Offset(100, 76));
    await tester.tapAt(const Offset(200, 700));
    await tester.pumpAndSettle();
    expect(world.taps, isEmpty);
    expect(shown(tester).title, 'Title groups');
  });

  testWidgets('Skip ends it, fading out where it is', (tester) async {
    final world = await pumpSample(tester);
    await startSample(tester, world);
    var ended = false;
    world.run!.then((_) => ended = true);
    await tester.tap(find.text(strings.tourSkip).hitTestable());
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(bubble(), findsOneWidget, reason: 'still fading');
    await tester.pumpAndSettle();
    expect(bubble(), findsNothing);
    expect(ended, isTrue);
    expect(world.stage.opened, isEmpty);
  });

  testWidgets("Android's back gesture ends it", (tester) async {
    final world = await pumpSample(tester);
    await startSample(tester, world);
    var ended = false;
    world.run!.then((_) => ended = true);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(bubble(), findsNothing);
    expect(ended, isTrue);
    // The screen under it is still there.
    expect(find.byType(TourAnchor), findsWidgets);
  });

  testWidgets('with no stop to show, nothing shows', (tester) async {
    final world = await pumpSample(tester);
    await startSample(
      tester,
      world,
      stops: [sampleStop('hidden', TourAnchorId.bell, shows: false)],
    );
    expect(bubble(), findsNothing);
    var ended = false;
    await world.run!.then((_) => ended = true);
    expect(ended, isTrue);
  });

  testWidgets('a stop that is the only one is the last, with Done', (
    tester,
  ) async {
    final world = await pumpSample(tester);
    await startSample(
      tester,
      world,
      stops: [sampleStop('only', TourAnchorId.newEvent)],
    );
    expect(shown(tester).count, 1);
    expect(find.text(strings.tourDone).hitTestable(), findsOneWidget);
  });

  group('Motion 48', () {
    testWidgets('from the offer the dim comes in first, then the ring pops '
        'and the tip rises', (tester) async {
      final world = await pumpSample(tester);
      world.run = TourRunner(
        stops: sampleStops,
        stageOf: (_) => world.stage,
      ).start(world.home, from: TourStart.offer);
      await tester.pump();
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(_opacity(tester, _ring()), 0, reason: 'the dim first');
      expect(_opacity(tester, _dim()), greaterThan(0));
      await tester.pump(AppDurations.durationFast);
      await tester.pump(AppDurations.durationBase ~/ 4);
      expect(_opacity(tester, _ring()), greaterThan(0));
      expect(_tipShift(tester), greaterThan(0), reason: 'rising');
      expect(_ringScaleNow(tester), greaterThan(1), reason: 'popping in');
      await tester.pumpAndSettle();
      expect(_tipShift(tester), 0);
    });

    testWidgets('from Settings the dim and the first stop fade in together', (
      tester,
    ) async {
      final world = await pumpSample(tester);
      world.run = TourRunner(
        stops: sampleStops,
        stageOf: (_) => world.stage,
      ).start(world.home, from: TourStart.settings);
      await tester.pump();
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(_opacity(tester, _dim()), greaterThan(0));
      expect(_opacity(tester, _ring()), greaterThan(0));
      expect(_tipShift(tester), 0, reason: 'a fade, nothing rises');
      await tester.pumpAndSettle();
    });

    testWidgets('with Reduce Motion each stop crossfades in place: no glide, '
        'no pop, no rise', (tester) async {
      final world = await pumpSample(tester, reduceMotion: true);
      await startSample(tester, world);
      await tester.tap(find.text(strings.tourNext).hitTestable());
      await tester.pump();
      for (var i = 0; i < 8; i++) {
        await tester.pump(AppDurations.durationFast ~/ 4);
        final spot = _spotNow(tester);
        expect(
          spot == const Rect.fromLTWH(12, 50, 182, 52) ||
              spot == const Rect.fromLTWH(290, 54, 44, 44),
          isTrue,
          reason: 'the spot jumps, it never glides: $spot',
        );
        expect(_tipShift(tester), 0);
        expect(_ringScaleNow(tester), 1);
      }
      await tester.pumpAndSettle();
      expect(shown(tester).title, 'Title new');
    });
  });

  testWidgets('a screen reader hears "Tip 1 of 6", the title and the line, '
      'and nothing under the dim', (tester) async {
    final handle = tester.ensureSemantics();
    final world = await pumpSample(tester);
    await startSample(tester, world);
    expect(
      tester.getSemantics(bubble()),
      matchesSemantics(
        label: strings.tourTipOf(1, 6),
        children: [
          matchesSemantics(isHeader: true, label: 'Title groups'),
          matchesSemantics(label: 'What you can do with groups, in one line.'),
          matchesSemantics(
            isButton: true,
            hasTapAction: true,
            isEnabled: true,
            hasEnabledState: true,
            label: strings.tourSkip,
          ),
          matchesSemantics(
            isButton: true,
            hasTapAction: true,
            isEnabled: true,
            hasEnabledState: true,
            label: strings.tourNext,
          ),
        ],
      ),
    );
    handle.dispose();
  });
}

Finder _ring() => find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter is TipRingPainter,
);
Finder _dim() => find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter is TipDimPainter,
);

double _opacity(WidgetTester tester, Finder painted) => tester
    .widget<Opacity>(
      find.ancestor(of: painted, matching: find.byType(Opacity)).first,
    )
    .opacity;

/// How far below its place the bubble is, as it rises.
double _tipShift(WidgetTester tester) {
  final move = tester.widget<Transform>(
    find
        .ancestor(of: find.byType(TipBubble), matching: find.byType(Transform))
        .first,
  );
  return move.transform.getTranslation().y;
}

Rect _spotNow(WidgetTester tester) =>
    (tester.widget<CustomPaint>(_dim()).painter! as TipDimPainter)
        .spot
        .outerRect;

double _ringScaleNow(WidgetTester tester) => tester
    .widget<Transform>(
      find.ancestor(of: _ring(), matching: find.byType(Transform)).first,
    )
    .transform
    .getMaxScaleOnAxis();
