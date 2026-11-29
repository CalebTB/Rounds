import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/toast/toast_entrance.dart';
import 'package:rounds/core/widgets/toast/toast_view.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'harness.dart';

Widget showing(List<AppToastMessage> messages) => Builder(
  builder: (context) => AppButton(
    label: 'Show',
    onPressed: () {
      for (final message in messages) {
        ToastHost.of(context).show(message);
      }
    },
  ),
);

Future<void> show(
  WidgetTester tester,
  List<AppToastMessage> messages, {
  double width = 390,
  double height = 844,
  double textScale = 1,
  bool reduceMotion = false,
}) async {
  await pumpComponent(
    tester,
    showing(messages),
    width: width,
    height: height,
    textScale: textScale,
    reduceMotion: reduceMotion,
    around: (page) => ToastHost(child: page),
  );
  await tester.tap(find.byType(AppButton));
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
}

/// The frames of a toast's leave: it starts, runs just past
/// `durationFast` (an animation ends on the first frame after its time),
/// and the host drops the toast. Counted, so a longer lifetime would fail.
Future<void> leave(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(AppDurations.durationFast + AppDurations.durationPress);
  await tester.pump();
}

void main() {
  testWidgets('a confirm shows, then leaves by itself after 3 seconds', (
    tester,
  ) async {
    await show(tester, [const AppToastMessage.confirm('Invite link copied')]);
    expect(find.text('Invite link copied'), findsOneWidget);
    expect(inkOf(tester, 'Invite link copied'), colors.onPlum);
    expect(paintedIn(colors.plum), findsWidgets);
    expect(paintedIn(colors.mint), findsOneWidget);

    // Still there just before its time is up…
    await tester.pump(
      const Duration(seconds: ToastTiming.confirmSeconds) -
          AppDurations.durationBase * 2,
    );
    expect(find.text('Invite link copied'), findsOneWidget);
    // …and gone once it is, after its leave.
    await tester.pump(AppDurations.durationBase * 2);
    await leave(tester);
    expect(find.text('Invite link copied'), findsNothing);
  });

  testWidgets('Undo calls back, is on-plum and has the draining bar', (
    tester,
  ) async {
    var undone = 0;
    await show(tester, [
      AppToastMessage.undo('Halloween party hidden', onUndo: () => undone++),
    ]);
    expect(inkOf(tester, 'Undo'), colors.onPlum);
    expect(
      find.descendant(
        of: find.byType(AppToastView),
        matching: find.byType(FractionallySizedBox),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(undone, 1);
    expect(find.text('Halloween party hidden'), findsNothing);
  });

  testWidgets('an Undo toast stays 5 seconds', (tester) async {
    await show(tester, [AppToastMessage.undo('Row hidden', onUndo: () {})]);
    await tester.pump(const Duration(seconds: ToastTiming.confirmSeconds));
    expect(find.text('Row hidden'), findsOneWidget);
    await tester.pump(
      const Duration(
        seconds: ToastTiming.actionSeconds - ToastTiming.confirmSeconds,
      ),
    );
    await leave(tester);
    expect(find.text('Row hidden'), findsNothing);
  });

  testWidgets('a problem stays until it is retried', (tester) async {
    var retried = 0;
    await show(tester, [
      AppToastMessage.problem(
        'Couldn’t send your RSVP. You’re still marked as Maybe.',
        onRetry: () => retried++,
      ),
    ]);
    await tester.pump(const Duration(seconds: ToastTiming.actionSeconds * 2));
    expect(find.textContaining('Couldn’t send'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(retried, 1);
    expect(find.textContaining('Couldn’t send'), findsNothing);
  });

  testWidgets('a swipe down dismisses it', (tester) async {
    await show(tester, [
      AppToastMessage.problem('Couldn’t load', onRetry: () {}),
    ]);
    await tester.fling(
      find.text('Couldn’t load'),
      const Offset(0, AppSizes.toastMin),
      AppSizes.contentMax,
    );
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t load'), findsNothing);
  });

  testWidgets('a new toast replaces the old one', (tester) async {
    await show(tester, [
      const AppToastMessage.confirm('Invite link copied'),
      const AppToastMessage.confirm('Address copied'),
    ]);
    await tester.pump(AppDurations.durationFast);
    await tester.pump(AppDurations.durationBase);
    expect(find.text('Address copied'), findsOneWidget);
    expect(find.text('Invite link copied'), findsNothing);
  });

  testWidgets('it rises from below on the motion tokens', (tester) async {
    await pumpComponent(
      tester,
      showing([const AppToastMessage.confirm('Copied')]),
      around: (page) => ToastHost(child: page),
    );
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 2);
    final rising = tester.getTopLeft(find.text('Copied')).dy;
    await tester.pump(AppDurations.durationBase ~/ 2);
    expect(tester.getTopLeft(find.text('Copied')).dy, lessThan(rising));
  });

  testWidgets('a Settle toast rises space-4 on Settle and fades in over '
      'durationFast (Motion 23); it leaves in durationFast', (tester) async {
    await pumpComponent(
      tester,
      showing([
        const AppToastMessage.confirm(
          'You’re in The Usuals',
          entrance: AppToastEntrance.settle,
        ),
      ]),
      around: (page) => ToastHost(child: page),
    );
    final words = find.text('You’re in The Usuals');
    final motion = find.byType(ToastEntranceMotion);
    double clear() => tester
        .widget<FadeTransition>(
          find.descendant(of: motion, matching: find.byType(FadeTransition)),
        )
        .opacity
        .value;
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    expect(
      find.descendant(of: motion, matching: find.byType(SlideTransition)),
      findsNothing,
    );
    final start = tester.getTopLeft(words).dy;
    expect(clear(), 0);

    await tester.pump(AppDurations.durationFast);
    expect(clear(), 1);
    final faded = tester.getTopLeft(words).dy;
    await tester.pump(AppDurations.durationBase - AppDurations.durationFast);
    final landed = tester.getTopLeft(words).dy;
    expect(start - landed, closeTo(AppSpacing.space4, 0.01));
    expect(faded, inExclusiveRange(landed, start));
    expect(
      faded - landed,
      closeTo(
        AppSpacing.space4 *
            (1 -
                AppEasing.easeSettle.transform(
                  AppDurations.durationFast.inMicroseconds /
                      AppDurations.durationBase.inMicroseconds,
                )),
        0.01,
      ),
    );

    ToastHost.of(tester.element(find.byType(AppButton))).hide();
    await leave(tester);
    expect(words, findsNothing);
  });

  testWidgets('with Reduce Motion on it fades instead', (tester) async {
    await show(tester, [
      const AppToastMessage.confirm('Copied'),
    ], reduceMotion: true);
    final toast = find.byType(AppToastView);
    expect(
      find.ancestor(of: toast, matching: find.byType(FadeTransition)),
      findsWidgets,
    );
    expect(
      find.ancestor(of: toast, matching: find.byType(SlideTransition)),
      findsNothing,
    );
  });

  for (final width in [smallPhone, largePhone]) {
    testWidgets('nothing overflows at $width wide and the largest text', (
      tester,
    ) async {
      await show(
        tester,
        [
          AppToastMessage.problem(
            'Couldn’t send your RSVP. You’re still marked as Maybe.',
            onRetry: () {},
          ),
        ],
        width: width,
        textScale: largestText,
      );
      expect(tester.takeException(), isNull);
    });
  }

  group('at large text', () {
    setUpAll(loadRoboto);

    const long =
        'Couldn’t start Wednesday Night Mario Kart Champions WWW. Check your '
        'connection and try again.';

    Finder message() => find.text(long);
    Finder retry() => find.text('Retry');

    testWidgets('at the default size, Retry sits beside the message', (
      tester,
    ) async {
      await show(tester, [
        AppToastMessage.problem(long, onRetry: () {}),
      ], width: smallPhone);
      final words = tester.getRect(message());
      expect(tester.getRect(retry()).left, greaterThan(words.right));
      // It fits, so it doesn't scroll.
      expect(
        find.ancestor(of: message(), matching: find.byType(Scrollable)),
        findsNothing,
      );
    });

    testWidgets(
      'once Retry would take more than a third of the width it shares '
      'with the message, it goes under it, at the end',
      (tester) async {
        await show(
          tester,
          [AppToastMessage.problem(long, onRetry: () {})],
          width: smallPhone,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        final words = tester.getRect(message());
        final action = tester.getRect(retry());
        expect(action.top, greaterThanOrEqualTo(words.bottom));
        final toast = tester.getRect(find.byType(AppToastView));
        expect(action.right, lessThan(toast.right));
        expect(action.right, greaterThan(toast.center.dx));
      },
    );

    testWidgets('a message taller than the room scrolls inside the toast, '
        'which stays on screen with Retry, at about 3.1x on the smallest '
        'phone', (tester) async {
      var retried = 0;
      await show(
        tester,
        [AppToastMessage.problem(long, onRetry: () => retried++)],
        width: smallPhone,
        height: 568,
        textScale: 3.1,
      );
      expect(tester.takeException(), isNull);
      final toast = tester.getRect(find.byType(AppToastView));
      expect(toast.top, greaterThanOrEqualTo(0));
      expect(toast.bottom, lessThanOrEqualTo(568));
      expect(
        find.ancestor(of: message(), matching: find.byType(Scrollable)),
        findsOneWidget,
      );
      await expectReachable(tester, message(), tappable: false);
      await expectReachable(tester, retry());
      await tester.tap(retry());
      await tester.pump();
      expect(retried, 1);
    });

    testWidgets('with Bold Text on, a message that would fit in its '
        'regular weight but not in bold scrolls, and no line is cut off', (
      tester,
    ) async {
      const words = 'Couldn’t refresh. Check your connection and pull again.';
      Finder said() => find.text(words);
      // A confirm toast as wide as on a 402-point phone, such as the iPhone
      // 17, at about 3.1x: bold takes the message onto one more line.
      const toastWidth = 370.0;
      Future<void> pump({required bool bold, required double room}) =>
          pumpComponent(
            tester,
            SizedBox(
              height: room,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: AppToastView(
                  message: AppToastMessage.confirm(words),
                  onAction: () {},
                ),
              ),
            ),
            width: toastWidth,
            inList: false,
            textScale: 3.1,
            boldText: bold,
          );

      await pump(bold: false, room: 800);
      final regular = tester.getSize(said()).height;
      final roomForRegular = tester.getSize(find.byType(AppToastView)).height;
      expect(
        find.ancestor(of: said(), matching: find.byType(Scrollable)),
        findsNothing,
        reason: 'in its regular weight it fits',
      );

      await pump(bold: true, room: roomForRegular + 1);
      await tester.pump();
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: said(), matching: find.byType(RichText)),
      );
      expect(
        paragraph.getMaxIntrinsicHeight(paragraph.size.width),
        greaterThan(regular),
        reason: 'bold needs another line',
      );
      expect(tester.takeException(), isNull);
      expect(
        find.ancestor(of: said(), matching: find.byType(Scrollable)),
        findsOneWidget,
      );
      await expectReachable(tester, said(), tappable: false);
    });

    // Join's toast for the longest group name: at about 3.1x on the
    // smallest phone "Wednesday" is wider than the room beside the alert,
    // though not than the toast.
    const longest =
        'Couldn’t create Wednesday Night Mario Kart Champions WWW. Check your '
        'connection and try again.';

    for (final width in [smallPhone, 390.0, largePhone]) {
      for (final scale in [1.0, largestText, 3.1]) {
        testWidgets('no word breaks at $width wide and ${scale}x text: the '
            'icon goes over the message once its widest word would not fit '
            'beside it', (tester) async {
          for (final message in [
            AppToastMessage.problem(longest, onRetry: () {}),
            AppToastMessage.confirm(longest),
          ]) {
            await show(tester, [message], width: width, textScale: scale);
            expect(tester.takeException(), isNull);
            expectNoBrokenWords(tester, within: find.byType(AppToastView));
            final toast = tester.getRect(find.byType(AppToastView));
            final words = tester.getRect(find.text(longest));
            final icon = tester.getRect(
              find
                  .descendant(
                    of: find.byType(AppToastView),
                    matching: find.byType(AppIcon),
                  )
                  .first,
            );
            final start = toast.left + AppSpacing.space4;
            if (words.top >= icon.bottom) {
              // Over it, at its start.
              expect(words.left, moreOrLessEquals(start));
              expect(
                icon.center.dx,
                moreOrLessEquals(start + AppSizes.iconMd / 2),
              );
            } else {
              expect(
                words.left,
                moreOrLessEquals(start + AppSizes.iconMd + AppSpacing.space3),
              );
              expect(icon.center.dy, moreOrLessEquals(toast.center.dy));
            }
          }
        });
      }
    }

    testWidgets('at the default size the icon sits beside the message, '
        'centred, and the toast is toast-min tall', (tester) async {
      await show(tester, [AppToastMessage.confirm('Copied')]);
      final toast = tester.getRect(find.byType(AppToastView));
      expect(toast.height, AppSizes.toastMin);
      final check = tester.getRect(find.byType(AppIcon));
      expect(check.center.dy, moreOrLessEquals(toast.center.dy));
      expect(
        tester.getRect(find.text('Copied')).left,
        moreOrLessEquals(
          toast.left + AppSpacing.space4 + AppSizes.iconMd + AppSpacing.space3,
        ),
      );
    });

    testWidgets('taps around a toast still reach the screen under it', (
      tester,
    ) async {
      await show(tester, [
        AppToastMessage.problem('Couldn’t refresh', onRetry: () {}),
      ]);
      var taps = 0;
      await pumpComponent(
        tester,
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => taps++,
          child: const SizedBox.expand(),
        ),
        inList: false,
        around: (page) => ToastHost(
          child: Builder(
            builder: (context) {
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => ToastHost.of(context).show(
                  AppToastMessage.problem('Couldn’t refresh', onRetry: () {}),
                ),
              );
              return page;
            },
          ),
        ),
      );
      await tester.pump();
      await tester.pump(AppDurations.durationBase);
      expect(find.byType(AppToastView), findsOneWidget);
      await tester.tapAt(const Offset(195, 100));
      expect(taps, 1);
    });
  });
}
