import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/after_home/after_home_show.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';
import 'package:rounds/features/tour/offer/tour_offer_group.dart';
import 'package:rounds/features/tour/offer/tour_offer_picture.dart';
import 'package:rounds/features/tour/tour_offer.dart';
import 'package:rounds/features/tour/tour_providers.dart';
import 'package:rounds/features/tour/tour_runner.dart';

import '../../../core/widgets/harness.dart';
import 'offer_support.dart';

/// The tour's offer (tour-1, Part C; Done when 7, on the light board, and
/// what it does). Motion 47, Reduce Motion, the largest text and screen
/// readers are in tour_offer_motion_test.dart. The board goldens come at
/// the join.
void main() {
  group('the offer (V2TourOffer)', () {
    testWidgets('the window alone over the blur: the coral overline with the '
        'compass, Take the tour and the X; no peeks and no dots', (
      tester,
    ) async {
      await openOffer(tester);
      expect(offer, findsOneWidget);
      expect(find.text('NEW TO ROUNDS'), findsOneWidget);
      expect(inkOf(tester, 'NEW TO ROUNDS'), colors.coralInk);
      final compass = tester.widget<AppIcon>(
        find.byWidgetPredicate(
          (w) => w is AppIcon && w.icon == AppIcons.compass,
        ),
      );
      expect(compass.color, colors.coralInk);
      expect(find.text('Take the tour'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Take the tour')).style?.fontSize,
        AppTextStyles.title1.fontSize,
      );
      expect(find.bySemanticsLabel('Not now'), findsWidgets);
      expect(find.byType(WindowDots), findsNothing);
      final window = offerWindow(tester)!;
      expect(window.left, closeTo(windowInset, 0.01));
      expect(window.right, closeTo(390 - windowInset, 0.01));
      final shown = [
        for (final element in find.byType(AppWindow).evaluate())
          if (element.findAncestorWidgetOfExactType<Visibility>()?.visible ??
              true)
            element,
      ];
      expect(shown, hasLength(1), reason: 'no neighbour peeks in');
    });

    testWidgets('inside: the drawing of a tip, A quick look around and the '
        'line that names the group and mentions Settings', (tester) async {
      await openOffer(tester);
      final window = offerWindow(tester)!;
      final picture = tester.getRect(find.byType(TourOfferPicture).last);
      expect(window.contains(picture.center), isTrue);
      expect(picture.width / picture.height, closeTo(16 / 9, 0.01));
      final heading = find.text('A quick look around').last;
      expect(
        tester.widget<Text>(heading).style?.fontSize,
        AppTextStyles.title2.fontSize,
      );
      expect(tester.getRect(heading).top, greaterThan(picture.bottom));
      const line =
          'A few short stops show where things are in The Usuals. Skip any '
          'time, or take it later from Settings.';
      expect(find.text(line), findsWidgets);
      expect(inkOf(tester, line), colors.textMuted);
    });

    testWidgets('under it Show me, then a plain Not now', (tester) async {
      await openOffer(tester);
      final window = offerWindow(tester)!;
      final showMe = tester.getRect(find.text('Show me'));
      final notNow = tester.getRect(find.text('Not now'));
      expect(showMe.top, greaterThan(window.bottom));
      expect(notNow.top, greaterThan(showMe.bottom));
      expect(inkOf(tester, 'Show me'), colors.onPlum);
      expect(inkOf(tester, 'Not now'), colors.textMuted);
    });

    testWidgets('the drawing: New ringed in coral, the tip raised under it', (
      tester,
    ) async {
      await openOffer(tester);
      final ring = find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            ((w.decoration as BoxDecoration).boxShadow?.any(
                  (s) => s.color == colors.coral,
                ) ??
                false),
      );
      expect(
        find.descendant(of: find.byType(TourOfferPicture).last, matching: ring),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(TourOfferPicture).last,
          matching: paintedIn(colors.raised),
        ),
        findsWidgets,
      );
    });
  });

  group('what it does', () {
    testWidgets('Show me: the window goes, then the tour starts from the '
        'offer, and it completes true', (tester) async {
      final runner = FakeTourRunner();
      final opening = await openOffer(tester, runner: runner);
      await tester.tap(find.text('Show me'));
      await tester.pumpAndSettle();
      expect(offer, findsNothing);
      expect(runner.starts, [TourStart.offer]);
      expect(runner.offerUpAtStart, [false], reason: 'after the window');
      expect(opening.showMe, isTrue);
    });

    Future<void> endsIt(
      WidgetTester tester,
      Future<void> Function() close,
    ) async {
      final runner = FakeTourRunner();
      final opening = await openOffer(tester, runner: runner);
      await close();
      await tester.pumpAndSettle();
      expect(offer, findsNothing);
      expect(find.text('Open'), findsOneWidget);
      expect(runner.starts, isEmpty);
      expect(opening.showMe, isFalse);
    }

    testWidgets('Not now ends it, with no tour', (tester) async {
      await endsIt(tester, () => tester.tap(find.text('Not now')));
    });

    testWidgets('the X ends it', (tester) async {
      await endsIt(tester, () => tester.tap(find.byType(AppIconButton)));
    });

    testWidgets('a tap on the blur ends it', (tester) async {
      await endsIt(tester, () => tester.tapAt(const Offset(195, 830)));
    });

    testWidgets('a tap on the window doesn’t', (tester) async {
      await openOffer(tester);
      await tester.tapAt(offerWindow(tester)!.center);
      await tester.pumpAndSettle();
      expect(offer, findsOneWidget);
    });

    testWidgets('a swipe down ends it', (tester) async {
      await endsIt(
        tester,
        () => tester.fling(find.byType(WindowDeck), const Offset(0, 300), 1500),
      );
    });

    testWidgets('Android’s back gesture ends it', (tester) async {
      await endsIt(tester, () async {
        await tester.binding.handlePopRoute();
      });
    });

    testWidgets('Show me twice starts one tour and closes only the offer', (
      tester,
    ) async {
      final runner = FakeTourRunner();
      await openOffer(tester, runner: runner);
      await tester.tap(find.text('Show me'));
      await tester.pump();
      await tester.tap(find.text('Show me'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(runner.starts, hasLength(1));
      expect(find.text('Open'), findsOneWidget);
    });

    testWidgets('with no group to name it shows nothing', (tester) async {
      final runner = FakeTourRunner();
      final opening = await openOffer(tester, group: null, runner: runner);
      expect(offer, findsNothing);
      expect(opening.showMe, isFalse);
      expect(runner.starts, isEmpty);
    });
  });

  testWidgets('dark: the same window, from the dark theme', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tourOfferGroupProvider.overrideWith((ref) async => 'The Usuals'),
          tourRunnerProvider.overrideWithValue(FakeTourRunner()),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: AppButton(
                  label: 'Open',
                  onPressed: () => const TourOfferOpener().open(
                    context,
                    AfterHomeDoor.coldStart,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pumpAndSettle();
    const dark = AppColors.dark;
    expect(inkOf(tester, 'NEW TO ROUNDS'), dark.coralInk);
    expect(inkOf(tester, 'Not now'), dark.textMuted);
    expect(
      find.descendant(
        of: find.byType(TourOfferPicture).last,
        matching: paintedIn(dark.raised),
      ),
      findsWidgets,
    );
  });
}
