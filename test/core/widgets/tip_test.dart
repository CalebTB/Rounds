import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/tip/tip_bubble.dart';
import 'package:rounds/core/widgets/tip/tip_fit.dart';
import 'package:rounds/core/widgets/tip/tip_place.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

/// The Tip component (tour-1, Builds 7 and 12; Tip README): where its
/// bubble goes, and how it holds at the largest text size (V2TourLarge).
void main() {
  group('TipPlace', () {
    const screen = Size(390, 844);
    const safe = EdgeInsets.only(top: 54, bottom: 34);

    test('a control near the top gets its bubble below, 18 from the spot', () {
      final place = TipPlace.of(
        spot: const Rect.fromLTWH(290, 54, 44, 44),
        screen: screen,
        safeArea: safe,
      );
      expect(place.side, TipSide.below);
      expect(place.room, const Rect.fromLTRB(16, 116, 374, 844 - 34 - 16));
      // V2TourStop: the pointer at 288 from the bubble's left, its middle
      // at the control's.
      expect(place.pointerLeft, 288 + 16 - 16);
    });

    test('a control low on the screen gets its bubble above', () {
      final place = TipPlace.of(
        spot: const Rect.fromLTWH(24, 511, 342, 52),
        screen: screen,
        safeArea: safe,
      );
      expect(place.side, TipSide.above);
      expect(place.room.bottom, 511 - 18);
      expect(place.room.top, 54 + 16);
      // V2TourStopLow: the pointer at 171, under the spot's middle.
      expect(place.pointerLeft, 171);
    });

    test('the pointer stays clear of the bubble\'s corners', () {
      final left = TipPlace.of(
        spot: const Rect.fromLTWH(0, 760, 20, 44),
        screen: screen,
        safeArea: safe,
      );
      expect(left.pointerLeft, AppRadii.radiusLg);
      final right = TipPlace.of(
        spot: const Rect.fromLTWH(375, 760, 15, 44),
        screen: screen,
        safeArea: safe,
      );
      expect(
        right.pointerLeft,
        358 - AppRadii.radiusLg - TourAmounts.pointerSize,
      );
    });
  });

  group('TipStep.spot', () {
    TipStep step(Rect control, double corner) => TipStep(
      control: control,
      corner: corner,
      title: 'T',
      line: 'L',
      index: 0,
      count: 1,
      label: 'Tip 1 of 1',
    );

    test('leaves space-1 round the control, its corners following it', () {
      final card = step(const Rect.fromLTWH(16, 274, 358, 64), 20).spot;
      expect(card.outerRect, const Rect.fromLTWH(12, 270, 366, 72));
      expect(card.tlRadiusX, 24);
      final round = step(const Rect.fromLTWH(294, 58, 36, 36), 999).spot;
      expect(round.tlRadiusX, 22);
    });
  });

  group('at the largest text on a small phone (V2TourLarge)', () {
    Future<TipLayerController> pump(
      WidgetTester tester, {
      double textScale = 3.1,
      Size size = const Size(375, 667),
      FakeViewPadding safe = const FakeViewPadding(top: 20),
      String line =
          'Plan something for the whole group, or just a few of you, from '
          'here.',
    }) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size
        ..padding = safe
        ..viewPadding = safe;
      addTearDown(tester.view.reset);
      final controller = TipLayerController();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          localeListResolutionCallback: (phone, _) => appLocaleFor(phone),
          builder: (context, page) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: page!,
          ),
          home: Scaffold(
            body: TipLayer(
              controller: controller,
              words: const TipWords(skip: 'Skip', next: 'Next', done: 'Done'),
              onSkip: () {},
              onNext: () {},
            ),
          ),
        ),
      );
      final entering = controller.enter(
        TipStep(
          control: const Rect.fromLTWH(279, 28, 36, 36),
          corner: AppRadii.radiusPill,
          title: 'New event',
          line: line,
          index: 2,
          count: 9,
          label: 'Tip 3 of 9',
        ),
      );
      await tester.pumpAndSettle();
      await entering;
      return controller;
    }

    Rect bubble(WidgetTester tester) => tester.getRect(
      find
          .descendant(
            of: find.byType(TipBubble),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );

    testWidgets('the bubble takes all the room below the control, Next and '
        'Skip stack full width at its foot, and the words scroll', (
      tester,
    ) async {
      await pump(tester);
      expect(tester.takeException(), isNull);
      final fit = tester.renderObject<RenderTipFit>(find.byType(TipFit));
      expect(fit.showsLarge, isTrue);
      expect(bubble(tester), const Rect.fromLTRB(16, 86, 359, 667 - 16));
      final next = tester.getRect(find.text('Next').hitTestable());
      final skip = tester.getRect(find.text('Skip').hitTestable());
      expect(
        next.bottom,
        lessThanOrEqualTo(skip.top),
        reason: 'Next over Skip',
      );
      final nextButton = tester.getRect(
        find.ancestor(
          of: find.text('Next').hitTestable(),
          matching: find.byType(AppButton),
        ),
      );
      expect(nextButton.width, 343 - 32);
      expect(
        find.descendant(
          of: find.byType(TipBubble),
          matching: find.byType(SingleChildScrollView),
        ),
        findsOneWidget,
      );
    });

    testWidgets('at the default size it holds at rest, sized to its words', (
      tester,
    ) async {
      // The test font's letters are each a square, far wider than the
      // app's, so the row needs a large phone here to fit as on the board.
      await pump(
        tester,
        textScale: 1,
        size: const Size(430, 932),
        safe: const FakeViewPadding(top: 59, bottom: 34),
      );
      final fit = tester.renderObject<RenderTipFit>(find.byType(TipFit));
      expect(fit.showsLarge, isFalse);
      final rect = bubble(tester);
      expect(rect.top, 64 + 4 + 18);
      expect(rect.bottom, lessThan(300));
      final next = tester.getRect(find.text('Next').hitTestable());
      final skip = tester.getRect(find.text('Skip').hitTestable());
      expect(skip.right, lessThan(next.left), reason: 'one row');
    });

    testWidgets('words that fit but a row that doesn\'t: the buttons stack '
        'and the bubble keeps to its words', (tester) async {
      await pump(tester, textScale: 1);
      final fit = tester.renderObject<RenderTipFit>(find.byType(TipFit));
      expect(fit.showsLarge, isTrue);
      expect(bubble(tester).bottom, lessThan(500));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tall line on a large phone still fits by itself', (
      tester,
    ) async {
      await pump(
        tester,
        textScale: 2,
        size: const Size(430, 932),
        safe: const FakeViewPadding(top: 59, bottom: 34),
        line: 'y ' * 44,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the bubble is raised', (tester) async {
      await pump(tester, textScale: 1);
      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(TipBubble),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((box.decoration as BoxDecoration).color, AppColors.light.raised);
    });
  });
}
