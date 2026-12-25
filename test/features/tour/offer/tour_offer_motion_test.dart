import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/after_home/after_home_show.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/tour/offer/tour_offer_picture.dart';

import '../../../core/widgets/harness.dart';
import 'offer_support.dart';

/// Motion 47 for the offer, Reduce Motion, the largest text size and
/// screen readers (tour-1, Part C; Done when 12 and 13 for the offer).
/// From Show me on, Motion 47 is the tour's (Part B): the opener only
/// starts it once the window has gone.
void main() {
  group('Motion 47 · The tour’s offer', () {
    testWidgets('after setup the window rises in duration-base on '
        'ease-settle as the blur comes in', (tester) async {
      await openOffer(tester, settle: false);
      expect(offer, findsOneWidget);
      await tester.pump(AppDurations.durationBase ~/ 4);
      final rising = offerWindow(tester)!;
      expect(veilOf(tester), inExclusiveRange(0, 0.7));
      await tester.pump(AppDurations.durationBase);
      final risen = offerWindow(tester)!;
      await tester.pumpAndSettle();
      expect(offerWindow(tester), risen);
      expect(rising.top, greaterThan(risen.top), reason: 'it rises');
      expect(veilOf(tester), closeTo(0.7, 0.001));
    });

    testWidgets('at a cold start it is already there, blur and all, nothing '
        'rising', (tester) async {
      await openOffer(tester, door: AfterHomeDoor.coldStart, settle: false);
      await tester.pump();
      expect(offer, findsOneWidget);
      final there = offerWindow(tester)!;
      expect(veilOf(tester), closeTo(0.7, 0.001), reason: 'the blur is in');
      await tester.pumpAndSettle();
      expect(offerWindow(tester), there, reason: 'nothing rises');
    });

    testWidgets('Not now drops the window and clears the blur in '
        'duration-fast', (tester) async {
      await openOffer(tester);
      final rest = offerWindow(tester)!;
      await tester.tap(find.text('Not now'));
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(offerWindow(tester)!.top, greaterThan(rest.top), reason: 'drops');
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(veilOf(tester), 0, reason: 'the blur has cleared');
      await tester.pumpAndSettle();
      expect(offer, findsNothing);
    });

    testWidgets('Show me drops it the same way before the tour starts', (
      tester,
    ) async {
      final runner = FakeTourRunner();
      await openOffer(tester, runner: runner);
      final rest = offerWindow(tester)!;
      await tester.tap(find.text('Show me'));
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(offerWindow(tester)!.top, greaterThan(rest.top));
      expect(runner.starts, isEmpty, reason: 'not while it leaves');
      await tester.pumpAndSettle();
      expect(runner.starts, hasLength(1));
    });
  });

  group('Reduce Motion', () {
    testWidgets('the blur and the window fade in without rising, in '
        'duration-fast', (tester) async {
      await openOffer(tester, reduceMotion: true, settle: false);
      await tester.pump(AppDurations.durationFast ~/ 2);
      final fading = offerWindow(tester);
      expect(veilOf(tester), inExclusiveRange(0, 0.7));
      await tester.pump(AppDurations.durationFast ~/ 2);
      final faded = offerWindow(tester);
      await tester.pumpAndSettle();
      expect(fading, faded, reason: 'nothing rises');
    });

    testWidgets('closing fades it out without dropping', (tester) async {
      await openOffer(tester, reduceMotion: true);
      final rest = offerWindow(tester)!;
      await tester.tap(find.text('Not now'));
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(offerWindow(tester), rest);
      await tester.pumpAndSettle();
      expect(offer, findsNothing);
    });
  });

  group('the largest text size', () {
    testWidgets('on an everyday phone the window takes the full width and '
        'its words scroll inside it; nothing is cut off', (tester) async {
      await openOffer(tester, textScale: largestText);
      expect(tester.takeException(), isNull);
      final window = offerWindow(tester)!;
      expect(window.left, closeTo(AppSpacing.space4, 0.01));
      expect(find.text('Show me'), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);
    });

    testWidgets('on the smallest phone everything scrolls together, and '
        'Show me can still be reached', (tester) async {
      final runner = FakeTourRunner();
      await openOffer(
        tester,
        width: smallPhone,
        height: 568,
        textScale: 3.1,
        runner: runner,
      );
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Show me'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Show me'));
      await tester.pumpAndSettle();
      expect(runner.starts, hasLength(1));
    });

    testWidgets('the drawing keeps its drawn size at every text size', (
      tester,
    ) async {
      Future<Size> controlAt(double textScale) async {
        await pumpComponent(
          tester,
          const TourOfferPicture(),
          textScale: textScale,
        );
        return tester.getSize(
          find
              .descendant(
                of: find.byType(TourOfferPicture),
                matching: find.byType(AppIcon),
              )
              .first,
        );
      }

      final drawn = await controlAt(1);
      expect(await controlAt(largestText), drawn);
      expect(tester.takeException(), isNull);
    });

    testWidgets('on a large phone it holds as drawn', (tester) async {
      await openOffer(tester, width: largePhone, height: 932);
      expect(tester.takeException(), isNull);
      expect(offerWindow(tester)!.left, closeTo(windowInset, 0.01));
    });
  });

  group('screen readers', () {
    testWidgets('a dialog named Take the tour; the title is a header; the '
        'drawing is one image', (tester) async {
      final handle = tester.ensureSemantics();
      await openOffer(tester);
      final route = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.scopesRoute == true &&
            w.properties.label == 'Take the tour',
      );
      expect(route, findsOneWidget);
      expect(
        tester.getSemantics(find.text('Take the tour')),
        matchesSemantics(label: 'Take the tour', isHeader: true),
      );
      expect(
        find.bySemanticsLabel(
          'Home’s top bar with New ringed in coral and a tip under it',
        ),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(
          find
              .bySemanticsLabel(
                'Home’s top bar with New ringed in coral and a tip under it',
              )
              .first,
        ),
        isSemantics(isImage: true),
      );
      expect(find.bySemanticsLabel('Show me'), findsOneWidget);
      expect(find.bySemanticsLabel('Not now'), findsWidgets);
      handle.dispose();
    });
  });
}
