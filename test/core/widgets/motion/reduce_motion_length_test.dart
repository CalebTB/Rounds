// With the phone's own Reduce Motion on, every Reduce Motion crossfade
// keeps its `durationFast` length, app-wide (Sprint 2, decision 24).
// Flutter cuts an ordinary AnimationController to a twentieth when the
// phone asks for less motion, so a crossfade would be over in about 10 ms.
//
// Each test turns the setting on as a real phone does, through the
// platform's accessibility features, then looks halfway through the
// crossfade (still partway) and at its end (done).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/fade_page.dart';
import 'package:rounds/core/navigation/push_page.dart';
import 'package:rounds/core/navigation/rise_page.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/choice/choice_track.dart';
import 'package:rounds/core/widgets/motion/card_open_route.dart';
import 'package:rounds/core/widgets/wheels/wheel_columns.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../../support/reachable.dart' show paintedOpacity;
import '../choice_support.dart';
import '../harness.dart';

/// Turns on the phone's own Reduce Motion, as iPhone's and Android's
/// settings do.
void phoneReducesMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Pumps [child] with the phone's Reduce Motion on.
Future<void> pumpReduced(WidgetTester tester, Widget child) async {
  phoneReducesMotion(tester);
  await pumpComponent(tester, child, reduceMotion: true);
}

/// Halfway through `durationFast` [finder] is partway in; at its end, all
/// the way.
Future<void> expectFadesInOverDurationFast(
  WidgetTester tester,
  Finder finder,
) async {
  await tester.pump();
  await tester.pump(AppDurations.durationFast ~/ 2);
  expect(
    paintedOpacity(tester, finder),
    inExclusiveRange(0, 1),
    reason: 'halfway through durationFast it is still fading in',
  );
  await tester.pump(AppDurations.durationFast ~/ 2);
  await tester.pump();
  expect(paintedOpacity(tester, finder), moreOrLessEquals(1));
}

late BuildContext page;

Widget get opener => Builder(
  builder: (context) {
    page = context;
    return const SizedBox.shrink();
  },
);

/// A toggle for a stateful sample.
class _Flip extends StatefulWidget {
  const _Flip(this.builder);

  final Widget Function(bool on) builder;

  @override
  State<_Flip> createState() => _FlipState();
}

class _FlipState extends State<_Flip> {
  bool on = false;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => setState(() => on = !on),
    child: widget.builder(on),
  );
}

void main() {
  testWidgets('the phone setting does cut an ordinary controller to a '
      'twentieth: what the app keeps its length against', (tester) async {
    await pumpReduced(tester, opener);
    final plain = AnimationController(
      vsync: tester,
      duration: AppDurations.durationFast,
    );
    addTearDown(plain.dispose);
    unawaited(plain.forward());
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 4);
    expect(plain.value, 1, reason: 'Flutter cut it short');
  });

  group('the shared animations keep their length', () {
    testWidgets('KeptOpacity', (tester) async {
      await pumpReduced(
        tester,
        _Flip(
          (on) => KeptOpacity(
            opacity: on ? 1 : 0,
            duration: MotionPlan.fade.duration,
            curve: MotionPlan.fade.curve,
            child: const Text('Shown'),
          ),
        ),
      );
      await tester.tap(find.byType(_Flip));
      await expectFadesInOverDurationFast(tester, find.text('Shown'));
    });

    testWidgets('KeptSwitcher', (tester) async {
      await pumpReduced(
        tester,
        _Flip(
          (on) => KeptSwitcher(
            duration: MotionPlan.fade.duration,
            switchInCurve: MotionPlan.fade.curve,
            switchOutCurve: MotionPlan.fade.curve,
            child: Text(on ? 'After' : 'Before', key: ValueKey(on)),
          ),
        ),
      );
      await tester.tap(find.byType(_Flip));
      await expectFadesInOverDurationFast(tester, find.text('After'));
    });

    testWidgets('RiseIn has no crossfade to keep: it is in place from the '
        'first frame', (tester) async {
      phoneReducesMotion(tester);
      await pumpComponent(
        tester,
        const RiseIn(child: Text('Up next')),
        reduceMotion: true,
      );
      expect(paintedOpacity(tester, find.text('Up next')), 1);
    });

    testWidgets('TickIn\'s crossfade from the old words to the new', (
      tester,
    ) async {
      await pumpReduced(
        tester,
        _Flip(
          (on) => TickIn(value: on, child: Text(on ? '3 going' : '2 going')),
        ),
      );
      await tester.tap(find.byType(_Flip));
      await expectFadesInOverDurationFast(tester, find.text('3 going'));
    });

    testWidgets('the tabs\' crossfade', (tester) async {
      await pumpReduced(
        tester,
        _Flip(
          (on) => SizedBox(
            height: AppSizes.rowMin,
            child: TabCrossfade(
              index: on ? 1 : 0,
              children: const [Text('Home'), Text('Crew')],
            ),
          ),
        ),
      );
      await tester.tap(find.byType(_Flip));
      await expectFadesInOverDurationFast(tester, find.text('Crew'));
    });

    testWidgets('the choice control\'s plum, crossfading between answers', (
      tester,
    ) async {
      await pumpReduced(tester, const AnswerHost(start: Answer.going));
      await tester.tap(find.text('Maybe'));
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      final partway = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(ChoiceTrack),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((box) => (box.decoration as BoxDecoration).color?.a ?? 0)
          .where((alpha) => alpha > 0 && alpha < 1);
      expect(partway, hasLength(2), reason: 'both plums mid-crossfade');
    });

    testWidgets('the skeleton stays still: it has no crossfade', (
      tester,
    ) async {
      await pumpReduced(tester, const SkeletonPulse(child: Text('Loading')));
      for (var frame = 0; frame < 5; frame++) {
        await tester.pump(AppDurations.durationFast);
        expect(paintedOpacity(tester, find.text('Loading')), 1);
      }
    });

    testWidgets('the text field\'s label, as it floats', (tester) async {
      await pumpReduced(tester, const AppTextField(label: 'First name'));
      await tester.tap(find.byType(AppTextField));
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      final faces = find.text('First name');
      final partway = [
        for (final face in faces.evaluate())
          paintedOpacity(tester, find.byElementPredicate((e) => e == face)),
      ].where((opacity) => opacity > 0 && opacity < 1);
      expect(partway, hasLength(2), reason: 'both faces mid-crossfade');
    });
  });

  group('every route keeps its length', () {
    Future<void> pushAndWatch(
      WidgetTester tester,
      Route<void> Function(BuildContext context) route,
    ) async {
      await pumpReduced(tester, opener);
      unawaited(Navigator.of(page).push(route(page)));
      await expectFadesInOverDurationFast(tester, find.text('Pushed'));
    }

    testWidgets('Motion 10\'s push', (tester) async {
      await pushAndWatch(
        tester,
        (context) => const PushPage<void>(
          child: Scaffold(body: Text('Pushed')),
        ).createRoute(context),
      );
    });

    testWidgets('a fade between setup places and the tabs', (tester) async {
      await pushAndWatch(
        tester,
        (context) => const FadePage<void>(
          child: Scaffold(body: Text('Pushed')),
        ).createRoute(context),
      );
    });

    testWidgets('the Create and Edit form\'s rise', (tester) async {
      await pushAndWatch(
        tester,
        (context) => const RisePage<void>(
          child: Scaffold(body: Text('Pushed')),
        ).createRoute(context),
      );
    });

    testWidgets('Motion 14\'s card to its page', (tester) async {
      final card = GlobalKey();
      await pumpReduced(
        tester,
        Column(
          children: [
            Text('Card', key: card),
            opener,
          ],
        ),
      );
      unawaited(
        Navigator.of(page).push(
          CardOpenRoute<void>(
            card: card,
            closed: () => const Text('Card'),
            builder: (_) => const Scaffold(body: Text('Pushed')),
          ),
        ),
      );
      await expectFadesInOverDurationFast(tester, find.text('Pushed'));
    });

    testWidgets('a sheet', (tester) async {
      await pumpReduced(tester, opener);
      unawaited(
        showAppSheet<void>(
          context: page,
          title: 'Where',
          builder: (_) => const Text('Pushed'),
        ),
      );
      await expectFadesInOverDurationFast(tester, find.text('Pushed'));
    });

    testWidgets('the iPhone date wheel', (tester) async {
      await pumpReduced(tester, opener);
      unawaited(
        showBirthdayWheel(
          page,
          month: 3,
          day: 9,
          year: null,
          firstYear: 1900,
          lastYear: 2026,
          onChanged: (_) {},
        ),
      );
      await expectFadesInOverDurationFast(tester, find.byType(WheelColumns));
    });
  });

  testWidgets('a toast keeps its whole lifetime, not a twentieth of it', (
    tester,
  ) async {
    phoneReducesMotion(tester);
    await pumpComponent(
      tester,
      reduceMotion: true,
      around: (page) => ToastHost(child: page),
      Builder(
        builder: (context) => GestureDetector(
          onTap: () => ToastHost.of(
            context,
          ).show(const AppToastMessage.confirm('Invite link copied')),
          child: const Text('Show'),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pump();
    // Looked at every 100 ms through the first half of its lifetime: cut
    // to a twentieth, it would be gone within a quarter of a second.
    const step = Duration(milliseconds: 100);
    final halfLife = const Duration(seconds: ToastTiming.confirmSeconds) ~/ 2;
    for (var shown = Duration.zero; shown < halfLife; shown += step) {
      await tester.pump(step);
      expect(find.text('Invite link copied'), findsOneWidget, reason: '$shown');
    }
    await tester.pumpAndSettle();
    expect(find.text('Invite link copied'), findsNothing);
  });
}
