import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/toast/toast_entrance.dart';
import 'package:rounds/core/widgets/toast/toast_view.dart';
import 'package:rounds/core/widgets/widgets.dart';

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
  double textScale = 1,
  bool reduceMotion = false,
}) async {
  await pumpComponent(
    tester,
    showing(messages),
    width: width,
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
}
