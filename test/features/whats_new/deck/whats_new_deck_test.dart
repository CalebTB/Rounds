import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/whats_new/whats_new_card.dart';

import '../../../core/widgets/harness.dart';
import 'deck_support.dart';

/// The deck's look and its controls (whats-new-1, Part B; Done when 7
/// and 8, on Part B's sample cards). The board goldens come at the join.
void main() {
  group('the deck (V2WhatsNew, V2WhatsNewCard, V2WhatsNewAlso)', () {
    testWidgets('opens on the first card under the heading, with dots and '
        'Next', (tester) async {
      await openDeck(tester, sampleRelease());
      expect(find.text('WHAT’S NEW IN 1.6'), findsOneWidget);
      expect(inkOf(tester, 'WHAT’S NEW IN 1.6'), colors.coralInk);
      expect(find.text('What’s new'), findsOneWidget);
      expect(find.bySemanticsLabel('Close'), findsOneWidget);
      expect(find.bySemanticsLabel('Card 1 of 5'), findsWidgets);
      expect(find.byType(WindowDots), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('Done'), findsNothing);
    });

    testWidgets('the blur is tinted with bg at 70%, in light and dark', (
      tester,
    ) async {
      await openDeck(tester, sampleRelease());
      final veil = tester.widget<ColoredBox>(
        find.descendant(
          of: find.byType(WindowBackdrop),
          matching: find.byType(ColoredBox),
        ),
      );
      expect(veil.color, colors.bg.withValues(alpha: 0.7));
      final blur = tester.widget<BackdropFilter>(find.byType(BackdropFilter));
      expect(blur.filter.toString(), contains('20.0'));
    });

    testWidgets('the next window peeks in at 94% and 70% a gap away, and '
        'every window is the tallest card’s height', (tester) async {
      await openDeck(tester, sampleRelease());
      final shown = windowRects(tester);
      expect(shown, hasLength(2), reason: 'the first card and the next');
      final current = shown.first;
      final next = shown.last;
      expect(current.left, closeTo(WhatsNewAmounts.sideInset, 0.01));
      expect(current.right, closeTo(390 - WhatsNewAmounts.sideInset, 0.01));
      expect(next.left, closeTo(current.right + AppSpacing.space3, 0.01));
      expect(next.width, closeTo(current.width * 0.94, 0.01));
      expect(next.height, closeTo(current.height * 0.94, 0.01));
      final peek = tester.widget<Opacity>(
        find
            .ancestor(
              of: find.byType(AppWindow).at(2),
              matching: find.byType(Opacity),
            )
            .first,
      );
      expect(peek.opacity, closeTo(0.7, 0.001));

      // The tallest card sets the height of every window, here card one's.
      final heights = <double>{};
      for (var i = 0; i < 5; i++) {
        heights.add(currentWindow(tester).height.roundToDouble());
        await tester.tap(find.text(i < 4 ? 'Next' : 'Done'));
        await tester.pumpAndSettle();
        if (i == 3) expect(find.text('Done'), findsOneWidget);
      }
      expect(heights, hasLength(1));
    });

    testWidgets('a shorter card keeps its words at the top, under the '
        'picture', (tester) async {
      await openDeck(tester, sampleRelease());
      final window = currentWindow(tester);
      final title = tester.getRect(find.text('Card one').last);
      expect(title.bottom, lessThan(window.bottom - AppSpacing.space6));
    });

    testWidgets('a card is its picture, title, line and where', (tester) async {
      await openDeck(tester, sampleRelease());
      final title = find.text('Card one').last;
      expect(
        tester.widget<Text>(title).style?.fontSize,
        AppTextStyles.title2.fontSize,
      );
      expect(inkOf(tester, 'In every chat'), colors.textSubtle);
      expect(find.bySemanticsLabel('Picture of one'), findsOneWidget);
    });

    testWidgets('Also new is the last window: its five lines, and Done', (
      tester,
    ) async {
      await openDeck(tester, sampleRelease());
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }
      expect(find.bySemanticsLabel('Card 5 of 5'), findsWidgets);
      expect(find.text('Also new'), findsWidgets);
      for (var i = 1; i <= 5; i++) {
        expect(find.text('Smaller thing $i'), findsWidgets);
      }
      expect(windowRects(tester), hasLength(2), reason: 'one peeks before');
      expect(find.text('Done'), findsOneWidget);
    });
  });

  group('a release with one card (V2WhatsNewOne)', () {
    testWidgets('shows one window, no peeks and no dots, and only Done', (
      tester,
    ) async {
      await openDeck(tester, oneCardRelease());
      expect(find.text('WHAT’S NEW IN 1.6.1'), findsOneWidget);
      expect(windowRects(tester), hasLength(1));
      expect(find.byType(WindowDots), findsNothing);
      expect(find.text('Next'), findsNothing);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(deck, findsNothing);
    });
  });

  group('a card for one kind of phone', () {
    testWidgets('an iPhone card doesn’t show on Android, and the dots count '
        'only what shows', (tester) async {
      final release = WhatsNewRelease(
        version: '1.6.0',
        cards: [
          sampleCard('both'),
          sampleCard('iphone', onlyOn: WhatsNewPhone.iPhone),
        ],
        also: sampleAlso(),
      );
      await openDeck(tester, release, platform: TargetPlatform.android);
      expect(find.bySemanticsLabel('Card 1 of 2'), findsWidgets);
      expect(find.text('Card iphone'), findsNothing);
    });
  });

  group('moving along (Done when 8)', () {
    testWidgets('Next goes on and a swipe right goes back; no Back button', (
      tester,
    ) async {
      await openDeck(tester, sampleRelease());
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Card 2 of 5'), findsWidgets);
      expect(find.text('Back'), findsNothing);
      await tester.fling(find.byType(WindowDeck), const Offset(200, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Card 1 of 5'), findsWidgets);
    });

    testWidgets('a swipe left goes on; a short drag goes back where it was', (
      tester,
    ) async {
      await openDeck(tester, sampleRelease());
      await tester.fling(find.byType(WindowDeck), const Offset(-200, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Card 2 of 5'), findsWidgets);
      expect(currentWindow(tester).left, WhatsNewAmounts.sideInset);
      await tester.timedDrag(
        find.byType(WindowDeck),
        const Offset(-60, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Card 2 of 5'), findsWidgets);
      expect(currentWindow(tester).left, WhatsNewAmounts.sideInset);
    });

    testWidgets('a swipe right on the first card stays there', (tester) async {
      await openDeck(tester, sampleRelease());
      await tester.fling(find.byType(WindowDeck), const Offset(200, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Card 1 of 5'), findsWidgets);
      expect(currentWindow(tester).left, WhatsNewAmounts.sideInset);
    });
  });

  group('closing, on any window (Done when 8)', () {
    Future<void> onCardTwo(WidgetTester tester) async {
      await openDeck(tester, sampleRelease());
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }

    testWidgets('the X closes it', (tester) async {
      await onCardTwo(tester);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(deck, findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });

    testWidgets('a tap on the blur closes it', (tester) async {
      await onCardTwo(tester);
      await tester.tapAt(const Offset(195, 830));
      await tester.pumpAndSettle();
      expect(deck, findsNothing);
    });

    testWidgets('a tap on a window doesn’t', (tester) async {
      await onCardTwo(tester);
      await tester.tapAt(
        currentWindow(tester).bottomCenter - const Offset(0, 8),
      );
      await tester.pumpAndSettle();
      expect(deck, findsOneWidget);
    });

    testWidgets('a swipe down closes it; a small one doesn’t', (tester) async {
      await onCardTwo(tester);
      await tester.timedDrag(
        find.byType(WindowDeck),
        const Offset(0, 30),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(deck, findsOneWidget);
      expect(currentWindow(tester).left, WhatsNewAmounts.sideInset);
      await tester.fling(find.byType(WindowDeck), const Offset(0, 300), 1500);
      await tester.pumpAndSettle();
      expect(deck, findsNothing);
    });

    testWidgets('Android’s back gesture closes it', (tester) async {
      await onCardTwo(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(deck, findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });

    testWidgets('Done twice closes only the deck', (tester) async {
      await openDeck(tester, oneCardRelease());
      await tester.tap(find.text('Done'));
      await tester.pump();
      await tester.tap(find.text('Done'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(deck, findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });
  });
}
