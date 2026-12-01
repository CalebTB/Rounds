// The in-app push banner (Motion 9 · Tabs + the bell, "Banner drops in,
// leaves at 3 s", Glide 450 ms; "In-app only"): how it comes in, how long
// it stays, what tapping and swiping do, Reduce Motion's crossfade, and
// the phone sizes and text sizes it holds at.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart'
    show largestTextScale, phoneTextScales, strings;
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'harness.dart';

const title = 'Friendsgiving is tomorrow';
const body = 'Sat, Nov 28 at 5 PM · Jordan’s place';

late StreamController<AppBannerMessage> arrivals;
late int opened;

AppBannerMessage message({String? t = title, String? b = body}) =>
    AppBannerMessage(title: t, body: b, onOpen: () => opened++);

Future<void> pumpHost(
  WidgetTester tester, {
  double width = 390,
  double height = 844,
  double textScale = 1,
  bool reduceMotion = false,
}) async {
  arrivals = StreamController<AppBannerMessage>.broadcast();
  addTearDown(arrivals.close);
  opened = 0;
  await pumpComponent(
    tester,
    const SizedBox.shrink(),
    width: width,
    height: height,
    safeArea: const FakeViewPadding(top: 47, bottom: 34),
    textScale: textScale,
    reduceMotion: reduceMotion,
    around: (page) => PushBannerHost(messages: arrivals.stream, child: page),
  );
}

/// A push arrives, and its first frame is drawn.
Future<void> arrive(WidgetTester tester, [AppBannerMessage? m]) async {
  arrivals.add(m ?? message());
  await tester.pump();
  await tester.pump();
}

Finder get banner => find.byType(AppPushBanner);

/// How far up from its place the banner is, as a share of its height.
double liftOf(WidgetTester tester) => tester
    .widget<SlideTransition>(
      find.ancestor(of: banner, matching: find.byType(SlideTransition)).first,
    )
    .position
    .value
    .dy;

void main() {
  testWidgets('it drops in from 1.4 times its height above, on Glide in '
      'durationBase, with the push\'s words and "now"', (tester) async {
    await pumpHost(tester);
    await arrive(tester);

    expect(find.text(title), findsOneWidget);
    expect(find.text(body), findsOneWidget);
    expect(find.text(strings.inAppBannerNow), findsOneWidget);
    expect(liftOf(tester), closeTo(-MotionAmounts.toastDrop, 0.01));

    await tester.pump(AppDurations.durationBase ~/ 2);
    final halfway = liftOf(tester);
    expect(halfway, closeTo(-MotionAmounts.toastDrop * 0.5, 0.05));
    await tester.pump(AppDurations.durationBase ~/ 2);
    expect(liftOf(tester), 0);
  });

  testWidgets('it sits at the top, under the status bar, on surface', (
    tester,
  ) async {
    await pumpHost(tester);
    await arrive(tester);
    await tester.pump(AppDurations.durationBase);

    final box = tester.getRect(banner);
    expect(box.top, 47);
    expect(box.left, AppSpacing.space2);
    expect(box.right, 390 - AppSpacing.space2);
    expect(paintedIn(colors.surface), findsWidgets);
  });

  testWidgets('it lifts away, fading, 3 seconds after it came', (tester) async {
    await pumpHost(tester);
    await arrive(tester);

    await tester.pump(PushBannerTiming.showsFor - AppDurations.durationPress);
    expect(liftOf(tester), 0);
    // Its stay ends on the first frame after 3 s (an animation ends on the
    // first frame past its time), and the lift starts on that frame.
    await tester.pump(AppDurations.durationPress);
    expect(liftOf(tester), 0);
    await tester.pump(AppDurations.durationPress);
    expect(liftOf(tester), 0);
    await tester.pump(AppDurations.durationBase ~/ 2);
    expect(liftOf(tester), lessThan(0));
    final fade = tester.widget<Opacity>(
      find.ancestor(of: banner, matching: find.byType(Opacity)).first,
    );
    expect(fade.opacity, inExclusiveRange(0, 1));

    await tester.pump(AppDurations.durationBase ~/ 2);
    await tester.pump(AppDurations.durationPress);
    await tester.pump();
    expect(banner, findsNothing);
    expect(PushBannerTiming.showsFor, const Duration(seconds: 3));
  });

  testWidgets('tapping it opens what it is about, and it goes', (tester) async {
    await pumpHost(tester);
    await arrive(tester);
    await tester.pump(AppDurations.durationBase);

    await tester.tap(banner);
    expect(opened, 1);
    await tester.pumpAndSettle();
    expect(banner, findsNothing);
  });

  testWidgets('touching it holds it past 3 seconds', (tester) async {
    await pumpHost(tester);
    await arrive(tester);
    await tester.pump(AppDurations.durationBase);

    final touch = await tester.startGesture(tester.getCenter(banner));
    await tester.pump(PushBannerTiming.showsFor * 2);
    expect(banner, findsOneWidget);
    await touch.cancel();
    await tester.pumpAndSettle();
    expect(banner, findsNothing);
    expect(opened, 0);
  });

  testWidgets('swiping it up sends it away without opening it', (tester) async {
    await pumpHost(tester);
    await arrive(tester);
    await tester.pump(AppDurations.durationBase);

    await tester.fling(banner, const Offset(0, -80), 800);
    await tester.pumpAndSettle();
    expect(banner, findsNothing);
    expect(opened, 0);
  });

  testWidgets('a new push replaces the one showing', (tester) async {
    await pumpHost(tester);
    await arrive(tester);
    await tester.pump(AppDurations.durationBase);

    await arrive(tester, message(t: 'Sam nudged you', b: 'Reply to Pizza'));
    await tester.pumpAndSettle();
    expect(find.text('Sam nudged you'), findsNothing, reason: 'gone at 3 s');

    await arrive(tester, message(t: 'Sam nudged you', b: 'Reply to Pizza'));
    await tester.pump(AppDurations.durationBase);
    expect(find.text(title), findsNothing);
    expect(find.text('Sam nudged you'), findsOneWidget);
  });

  testWidgets('a push with no words shows nothing', (tester) async {
    await pumpHost(tester);
    await arrive(tester, message(t: null, b: ''));
    expect(banner, findsNothing);
  });

  testWidgets('with Reduce Motion it fades in and out in durationFast, '
      'and nothing moves', (tester) async {
    await pumpHost(tester, reduceMotion: true);
    await arrive(tester);

    expect(
      find.ancestor(of: banner, matching: find.byType(SlideTransition)),
      findsNothing,
    );
    FadeTransition fade() => tester.widget<FadeTransition>(
      find.ancestor(of: banner, matching: find.byType(FadeTransition)).first,
    );
    expect(fade().opacity.value, 0);
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(fade().opacity.value, inExclusiveRange(0, 1));
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(fade().opacity.value, 1);
    final placed = tester.getRect(banner);

    await tester.pump(PushBannerTiming.showsFor - AppDurations.durationFast);
    await tester.pump(AppDurations.durationPress);
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(fade().opacity.value, inExclusiveRange(0, 1));
    expect(tester.getRect(banner), placed);
    await tester.pump(AppDurations.durationFast ~/ 2);
    await tester.pump(AppDurations.durationPress);
    await tester.pump();
    expect(banner, findsNothing);
  });

  group('sizes', () {
    setUpAll(loadRoboto);

    const longBody =
        'Wednesday Night Mario Kart Champions moved to Thursday at 8 PM, '
        'at Alexandria’s place on the far side of town';

    for (final width in [smallPhone, largePhone]) {
      for (final scale in phoneTextScales) {
        testWidgets('a long push can be read and tapped, at ${width}pt wide '
            'and ${scale}x text', (tester) async {
          await pumpHost(
            tester,
            width: width,
            height: width == smallPhone ? 568 : 932,
            textScale: scale,
          );
          await arrive(tester, message(b: longBody));
          await tester.pump(AppDurations.durationBase);

          await expectReachable(tester, banner);
          if (scale < largestTextScale) {
            await expectReachable(tester, find.text(longBody), tappable: false);
          }
          expectNoBrokenWords(tester, within: banner);
          expect(tester.takeException(), isNull);
          await tester.pumpAndSettle();
        });
      }
    }
  });
}
