import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'deck_support.dart';

/// Motion 46, Reduce Motion, the largest text size and screen readers
/// (whats-new-1, Part B; Done when 9 to 11, on Part B's sample cards).
void main() {
  group('Motion 46 · What’s new, card to card', () {
    testWidgets('from the gate it is simply there, blur and all, with '
        'nothing rising (Caleb, Dec 16)', (tester) async {
      await openDeck(
        tester,
        sampleRelease(),
        fromSettings: false,
        settle: false,
      );
      await tester.pump();
      expect(deck, findsOneWidget, reason: 'no beat before it');
      final there = currentWindow(tester);
      expect(_veil(tester), closeTo(0.7, 0.001), reason: 'the blur is in');
      await tester.pumpAndSettle();
      expect(currentWindow(tester), there, reason: 'nothing rises');
    });

    testWidgets('from Settings it rises in duration-base as the blur comes '
        'in', (tester) async {
      await openDeck(tester, sampleRelease(), settle: false);
      await tester.pump();
      expect(deck, findsOneWidget);
      await tester.pump(AppDurations.durationBase ~/ 4);
      final rising = currentWindowOrNull(tester);
      expect(_veil(tester), inExclusiveRange(0, 0.7));
      await tester.pump(AppDurations.durationBase);
      final risen = currentWindow(tester);
      await tester.pumpAndSettle();
      expect(currentWindow(tester), risen);
      expect(rising, isNotNull);
      expect(rising!.top, greaterThan(risen.top), reason: 'it rises');
    });

    testWidgets('Next slides the deck one window as the next grows to full '
        'size, in duration-base', (tester) async {
      await openDeck(tester, sampleRelease());
      final start = currentWindow(tester);
      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.pump(AppDurations.durationBase ~/ 2);
      final moving = windowRects(tester);
      expect(
        moving.every((rect) => (rect.left - start.left).abs() > 1),
        isTrue,
        reason: 'mid-way, no window sits where the current one rests',
      );
      final growing = moving.firstWhere((rect) => rect.left > start.left);
      expect(growing.width, inExclusiveRange(start.width * 0.94, start.width));
      await tester.pump(AppDurations.durationBase ~/ 2);
      await tester.pump();
      expect(currentWindow(tester), start);
    });

    testWidgets('a swipe follows the finger', (tester) async {
      await openDeck(tester, sampleRelease());
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(WindowDeck)),
      );
      await gesture.moveBy(const Offset(-30, 0));
      await gesture.moveBy(const Offset(-50, 0));
      await tester.pump();
      final first = windowRects(tester).first;
      expect(first.left, lessThan(WhatsNewAmounts.sideInset - 40));
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('closing drops the deck and clears the blur in '
        'duration-fast', (tester) async {
      await openDeck(tester, sampleRelease());
      final rest = currentWindow(tester);
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(
        currentWindowOrNull(tester, near: rest.left)!.top,
        greaterThan(rest.top),
      );
      await tester.pump(AppDurations.durationFast ~/ 2);
      final veil = tester.widget<ColoredBox>(
        find.descendant(
          of: find.byType(WindowBackdrop),
          matching: find.byType(ColoredBox),
        ),
      );
      expect(veil.color.a, 0, reason: 'the blur has cleared');
      await tester.pumpAndSettle();
      expect(deck, findsNothing);
    });

    testWidgets('the dot stretches into the pill as the card changes', (
      tester,
    ) async {
      await openDeck(tester, sampleRelease());
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      final dots = find.descendant(
        of: find.byType(WindowDots),
        matching: find.byType(AnimatedContainer),
      );
      expect(tester.getSize(dots.at(1)).width, WhatsNewAmounts.dotCurrentWidth);
      expect(tester.getSize(dots.at(0)).width, WhatsNewAmounts.dot);
      expect(tester.getSize(dots.at(0)).height, WhatsNewAmounts.dot);
    });
  });

  group('Reduce Motion', () {
    testWidgets('the blur and the deck fade in without rising, in '
        'duration-fast', (tester) async {
      await openDeck(
        tester,
        sampleRelease(),
        reduceMotion: true,
        settle: false,
      );
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      final fading = currentWindowOrNull(tester);
      final veil = tester.widget<ColoredBox>(
        find.descendant(
          of: find.byType(WindowBackdrop),
          matching: find.byType(ColoredBox),
        ),
      );
      expect(veil.color.a, inExclusiveRange(0, 0.7));
      await tester.pump(AppDurations.durationFast ~/ 2);
      final faded = currentWindow(tester);
      await tester.pumpAndSettle();
      expect(fading, faded, reason: 'nothing rises');
      expect(currentWindow(tester), faded, reason: 'done in duration-fast');
    });

    testWidgets('each card crossfades in place: nothing slides or grows', (
      tester,
    ) async {
      await openDeck(tester, sampleRelease(), reduceMotion: true);
      final rest = windowRects(tester);
      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(windowRects(tester).length, 3, reason: 'both neighbours peek');
      expect(currentWindow(tester), rest.first);
      final fade = tester.widget<FadeTransition>(
        find
            .descendant(
              of: find.byType(WindowDeck),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Card 2 of 5'), findsWidgets);
    });

    testWidgets('a swipe changes the card in place', (tester) async {
      await openDeck(tester, sampleRelease(), reduceMotion: true);
      await tester.fling(find.byType(WindowDeck), const Offset(-200, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Card 2 of 5'), findsWidgets);
      expect(currentWindow(tester).left, WhatsNewAmounts.sideInset);
    });
  });

  group('the largest text size (V2WhatsNewLarge)', () {
    testWidgets('on an everyday phone the neighbours step out, the window '
        'fills between the heading and the button, and its card scrolls', (
      tester,
    ) async {
      await openDeck(tester, sampleRelease(), textScale: 3.1);
      expect(tester.takeException(), isNull);
      expect(tester.widget<WindowDeck>(find.byType(WindowDeck)).fills, isTrue);
      final shown = windowRects(
        tester,
      ).where((rect) => rect.right > 0 && rect.left < 390).toList();
      expect(shown, hasLength(1), reason: 'no neighbour on screen');
      expect(shown.single.left, AppSpacing.space4);
      expect(shown.single.right, 390 - AppSpacing.space4);
      expect(
        find.descendant(
          of: find.byType(AppWindow),
          matching: find.byType(SingleChildScrollView),
        ),
        findsWidgets,
      );
      final heading = tester.getRect(find.text('What’s new'));
      final next = tester.getRect(find.text('Next'));
      expect(shown.single.top, greaterThan(heading.bottom));
      expect(shown.single.bottom, lessThan(next.top));
      expect(next.bottom, lessThanOrEqualTo(844));
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(find.text('Done'), findsOneWidget);
    });

    testWidgets('on the smallest phone nothing is cut off: when even the '
        'heading and the button leave no room, it all scrolls', (tester) async {
      await openDeck(
        tester,
        sampleRelease(),
        width: 320,
        height: 568,
        textScale: 3.1,
      );
      expect(tester.takeException(), isNull);
      final shown = windowRects(
        tester,
      ).where((rect) => rect.right > 0 && rect.left < 320).toList();
      expect(shown, hasLength(1), reason: 'no neighbour on screen');
      expect(shown.single.left, AppSpacing.space4);
      for (var i = 0; i < 4; i++) {
        await tester.ensureVisible(find.text('Next'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.ensureVisible(find.text('Done'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(deck, findsNothing);
    });

    testWidgets('the picture keeps its drawn size; the words grow', (
      tester,
    ) async {
      final scales = <double>[];
      await openDeck(
        tester,
        sampleRelease(
          seen: (context) =>
              scales.add(MediaQuery.textScalerOf(context).scale(10)),
        ),
        textScale: 2,
      );
      expect(scales, isNotEmpty);
      expect(scales.toSet(), {10});
    });

    testWidgets('on a large phone at the default size it holds as drawn', (
      tester,
    ) async {
      await openDeck(tester, sampleRelease(), width: 430, height: 932);
      expect(tester.widget<WindowDeck>(find.byType(WindowDeck)).fills, false);
      expect(windowRects(tester), hasLength(2));
    });

    testWidgets('a large phone at twice the text holds without cutting', (
      tester,
    ) async {
      await openDeck(
        tester,
        sampleRelease(),
        width: 430,
        height: 932,
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('screen readers', () {
    testWidgets('a dialog named What’s new; each window reads its place, '
        'then its title, line, where and picture', (tester) async {
      await openDeck(tester, sampleRelease());
      final dialog = tester.getSemantics(
        find
            .ancestor(
              of: find.byType(WindowFrame),
              matching: find.bySemanticsLabel('What’s new'),
            )
            .first,
      );
      expect(dialog.flagsCollection.scopesRoute, isTrue);
      expect(dialog.flagsCollection.namesRoute, isTrue);
      final window = tester.getSemantics(
        find.bySemanticsLabel('Card 1 of 5').first,
      );
      final heard = <String>[];
      window.visitChildren((node) {
        heard.add(node.label);
        return true;
      });
      expect(heard, [
        'Picture of one',
        'Card one',
        'Answer any message with a reaction, or reply under it.',
        'In every chat',
      ]);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Picture of one')),
        matchesSemantics(label: 'Picture of one', isImage: true),
      );
    });

    testWidgets('the heading is the first thing heard, as a header', (
      tester,
    ) async {
      await openDeck(tester, sampleRelease());
      expect(
        tester.getSemantics(find.text('What’s new')),
        matchesSemantics(label: 'What’s new', isHeader: true),
      );
      final heading = tester.getRect(find.text('What’s new'));
      expect(heading.top, lessThan(currentWindow(tester).top));
    });

    testWidgets('only the current window is heard; the peeks aren’t', (
      tester,
    ) async {
      await openDeck(tester, sampleRelease());
      expect(find.bySemanticsLabel('Card two'), findsNothing);
      expect(find.bySemanticsLabel('Card one'), findsOneWidget);
    });

    testWidgets('a one-card release reads as What’s new, with no count', (
      tester,
    ) async {
      await openDeck(tester, oneCardRelease());
      expect(find.bySemanticsLabel(RegExp('Card 1 of')), findsNothing);
    });

    testWidgets('closing from Settings sends focus back to the row', (
      tester,
    ) async {
      final events = <String>[];
      tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
        SystemChannels.accessibility,
        (message) async {
          events.add((message as Map)['type'] as String);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler(SystemChannels.accessibility, null),
      );
      await openDeck(tester, sampleRelease());
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(events, contains('focus'));
    });
  });
}

/// How opaque the `bg` veil over the blurred app is.
double _veil(WidgetTester tester) => tester
    .widget<ColoredBox>(
      find.descendant(
        of: find.byType(WindowBackdrop),
        matching: find.byType(ColoredBox),
      ),
    )
    .color
    .a;
