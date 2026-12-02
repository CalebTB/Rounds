import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/brand/circles_apart.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

CirclesMark markOf(WidgetTester tester) =>
    tester.widget<CirclesMark>(find.byType(CirclesMark));

void main() {
  group('the circles loader', () {
    Widget loader() => Center(
      child: CirclesLoader(colors: MarkColors.onPlum(AppColors.light)),
    );

    testWidgets('breathes and is heard once as Loading', (tester) async {
      await pumpComponent(tester, loader());
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      await tester.pump(AppDurations.durationLoader ~/ 4);
      expect(markOf(tester).breath, greaterThan(0));
      expect(markOf(tester).lensOpacity, 1);
      expect(tester.getSize(find.byType(CirclesMark)).width, AppSizes.avatarMd);
    });

    testWidgets('holds still with Reduce Motion on; only the lens fades', (
      tester,
    ) async {
      await pumpComponent(tester, loader(), reduceMotion: true);
      await tester.pump(AppDurations.durationLoader ~/ 4);
      expect(markOf(tester).breath, 0);
      expect(markOf(tester).lensOpacity, lessThan(1));
    });
  });

  group('the empty state', () {
    testWidgets('has its heading, line and one primary button', (tester) async {
      var started = 0;
      await pumpComponent(
        tester,
        EmptyState(
          title: 'No plans yet',
          message: 'Start something and everyone in the group gets it.',
          actionLabel: 'Start an event',
          actionIcon: AppIcons.plus,
          onAction: () => started++,
        ),
      );
      final heading = tester.widget<Text>(find.text('No plans yet'));
      expect(heading.style!.fontSize, AppTextStyles.title2.fontSize);
      expect(
        inkOf(tester, 'Start something and everyone in the group gets it.'),
        colors.textMuted,
      );
      expect(markOf(tester).colors, MarkColors.quiet(colors, colors.bg));
      await tester.tap(find.byType(AppButton));
      expect(started, 1);
    });

    testWidgets('drops the button when there is nothing to do', (tester) async {
      await pumpComponent(
        tester,
        const EmptyState(
          title: 'No past events',
          message: 'Events show here once they’ve happened.',
        ),
      );
      expect(find.byType(AppButton), findsNothing);
    });
  });

  group('the error state', () {
    testWidgets('Try again does the request again', (tester) async {
      var tries = 0;
      await pumpComponent(
        tester,
        ErrorState(
          title: 'Couldn’t load your events',
          message:
              'Check your connection and try again. Nothing has been lost.',
          onRetry: () => tries++,
        ),
      );
      expect(find.byType(CirclesApart), findsOneWidget);
      expect(paintedIn(colors.fill), findsOneWidget);
      await tester.tap(find.byType(AppButton));
      expect(tries, 1);
    });

    testWidgets('while retrying it shows the loader in the button', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        ErrorState(
          title: 'Couldn’t load your events',
          message: 'Nothing has been lost.',
          onRetry: () {},
          retrying: true,
        ),
      );
      expect(find.byType(CirclesLoader), findsOneWidget);
      expect(find.bySemanticsLabel('Trying again'), findsOneWidget);
    });

    testWidgets('a failed section keeps its card and offers Retry', (
      tester,
    ) async {
      var tries = 0;
      await pumpComponent(
        tester,
        AppCard(
          kind: AppCardKind.section,
          child: ErrorSectionRow(
            title: 'Balances didn’t load',
            message: 'What you see may be out of date.',
            onRetry: () => tries++,
          ),
        ),
      );
      await tester.tap(find.byType(AppButton));
      expect(tries, 1);
    });

    // A button keeps its size when it starts working only if it says what
    // it does while it works (Button README, "Width does not change"), so
    // the section's Retry passes its working label too.
    for (final (width, scale) in [
      (smallPhone, 1.0),
      (smallPhone, largestText),
      (largePhone, largestText),
    ]) {
      testWidgets('a section\'s Retry keeps its size when it starts trying '
          'again, at $width points and ${scale}x text', (tester) async {
        Future<Size> retry({required bool retrying}) async {
          await pumpComponent(
            tester,
            AppCard(
              kind: AppCardKind.section,
              child: ErrorSectionRow(
                title: 'Balances didn’t load',
                message: 'What you see may be out of date.',
                onRetry: () {},
                retrying: retrying,
              ),
            ),
            width: width,
            textScale: scale,
          );
          await tester.pump(AppDurations.durationFast);
          return tester.getSize(
            find
                .descendant(
                  of: find.byType(AppButton),
                  matching: find.byType(DecoratedBox),
                )
                .first,
          );
        }

        final resting = await retry(retrying: false);
        expect(await retry(retrying: true), resting);
        expect(find.byType(CirclesLoader), findsOneWidget);
      });
    }
  });

  group('the message line', () {
    /// 30 "0"s in the message style at [scale]: the boards' 30ch.
    double thirtyCh(double scale) {
      final painter = TextPainter(
        text: TextSpan(
          text: '0' * ComponentAmounts.messageMaxCharacters,
          style: AppTextStyles.callout,
        ),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.linear(scale),
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    const long =
        'Start something and everyone in the group gets the invite, '
        'with the day, the time and where.';

    for (final scale in [1.0, largestText]) {
      testWidgets('is at most 30 characters wide at text size $scale', (
        tester,
      ) async {
        // A tablet, so the line is narrower than the room it has.
        await pumpComponent(
          tester,
          Column(
            children: [
              const EmptyState(title: 'No plans yet', message: long),
              ErrorState(
                title: 'Couldn’t load your events',
                message: long,
                onRetry: () {},
              ),
            ],
          ),
          width: thirtyCh(scale) * 3,
          textScale: scale,
        );
        final limit = thirtyCh(scale);
        for (final line in tester.widgetList(find.text(long))) {
          final size = tester.getSize(find.byWidget(line));
          expect(size.width, lessThanOrEqualTo(limit));
          expect(size.width, greaterThan(limit / 2));
        }
      });
    }
  });

  group('the offline banner', () {
    final saved = DateTime(2026, 11, 27, 16, 12);

    testWidgets('says you are offline and when things were saved', (
      tester,
    ) async {
      await pumpComponent(tester, OfflineBanner.offline(savedAt: saved));
      expect(find.text('You’re offline'), findsOneWidget);
      expect(find.text('Showing what was saved at 4:12 PM.'), findsOneWidget);
      expect(paintedIn(colors.sunnyTint), findsOneWidget);
    });

    testWidgets('on a tab root it is one line', (tester) async {
      await pumpComponent(
        tester,
        OfflineBanner.offline(savedAt: saved, oneLine: true),
      );
      expect(find.text('Saved at 4:12 PM'), findsOneWidget);
    });

    testWidgets('in chat it is one line, what waits at its end', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        const OfflineBanner.offline(
          waiting: 'Messages send later',
          oneLine: true,
        ),
        // Room for both in the test font, whose letters are a square each.
        width: 900,
      );
      final title = tester.getRect(find.text('You’re offline'));
      final waiting = tester.getRect(find.text('Messages send later'));
      expect(waiting.left, greaterThan(title.right));
      expect(waiting.center.dy, closeTo(title.center.dy, 1));
    });

    testWidgets('back online is mint', (tester) async {
      await pumpComponent(tester, const OfflineBanner.backOnline());
      expect(find.text('Back online'), findsOneWidget);
      expect(inkOf(tester, 'Back online'), colors.mintInk);
      expect(paintedIn(colors.mintTint), findsOneWidget);
    });
  });

  for (final width in [smallPhone, largePhone]) {
    testWidgets('no state overflows at $width wide and the largest text', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        Column(
          children: [
            EmptyState(
              title: 'No plans yet',
              message: 'Start something and everyone in the group gets it.',
              actionLabel: 'Start an event',
              actionIcon: AppIcons.plus,
              onAction: () {},
            ),
            ErrorState(
              title: 'Couldn’t load your events',
              message: 'Nothing has been lost.',
              onRetry: () {},
            ),
            AppCard(
              child: EmptySectionRow(
                title: 'All square',
                message: 'Nobody owes anybody right now.',
                actionLabel: 'Add',
                onAction: () {},
              ),
            ),
            OfflineBanner.offline(
              savedAt: DateTime(2026, 11, 27, 16, 12),
              oneLine: true,
            ),
            const OfflineBanner.offline(
              waiting: 'Your RSVP will send when you’re back.',
            ),
          ],
        ),
        width: width,
        textScale: largestText,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
