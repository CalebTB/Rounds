// The skeleton's pulse (MvpHomeLoading, `rSk`; Loading README, Skeleton):
// every block fades between full and 45% opacity once every one and a half
// breaths of the loader, all in step, and holds still with Reduce Motion
// on, as the board's `prefers-reduced-motion` turns it off.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_skeleton.dart';
import 'package:rounds/features/home/home_skeleton.dart';

import 'harness.dart';

/// The opacity each skeleton block shows, in the order they are built.
List<double> pulses(WidgetTester tester) => [
  for (final fade in tester.widgetList<FadeTransition>(
    find.descendant(
      of: find.byType(SkeletonPulse),
      matching: find.byType(FadeTransition),
    ),
  ))
    fade.opacity.value,
];

/// Shows one block, then a second [later], as a screen whose skeleton
/// parts arrive at different times.
class LateBlock extends StatefulWidget {
  const LateBlock({super.key, required this.later});

  final Duration later;

  @override
  State<LateBlock> createState() => _LateBlockState();
}

class _LateBlockState extends State<LateBlock> {
  bool _both = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.later, () {
      if (mounted) setState(() => _both = true);
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SkeletonBlock(height: AppSizes.avatarSm),
      if (_both) const SkeletonBlock(height: AppSizes.avatarSm),
    ],
  );
}

void main() {
  group('the pulse', () {
    final length = skeletonPulseLength;

    test('is one and a half breaths of the loader', () {
      expect(
        length,
        AppDurations.durationLoader * MotionAmounts.skeletonPulseBreaths,
      );
    });

    test('full at each end, 45% at its middle', () {
      expect(skeletonPulseOpacityAt(Duration.zero), 1);
      expect(
        skeletonPulseOpacityAt(length ~/ 2),
        closeTo(MotionAmounts.skeletonPulseLow, 1e-9),
      );
      expect(skeletonPulseOpacityAt(length), 1);
      expect(skeletonPulseOpacityAt(length * 3), 1);
    });

    test('down and back up the same way, easing in and out', () {
      final quarter = skeletonPulseOpacityAt(length ~/ 4);
      expect(quarter, inExclusiveRange(MotionAmounts.skeletonPulseLow, 1));
      expect(skeletonPulseOpacityAt(length * 3 ~/ 4), closeTo(quarter, 1e-9));
      // Slow in: a tenth of the way down has barely moved.
      final early = 1 - skeletonPulseOpacityAt(length ~/ 20);
      expect(early, lessThan((1 - MotionAmounts.skeletonPulseLow) * 0.1));
    });
  });

  testWidgets('a skeleton pulses, and never settles', (tester) async {
    await pumpComponent(tester, const SkeletonList(rows: 2));
    await tester.pump(LoadingTiming.quietFor);
    final seen = <double>{};
    for (var i = 0; i < 12; i++) {
      await tester.pump(skeletonPulseLength ~/ 12);
      seen.addAll(pulses(tester));
    }
    expect(
      seen.reduce((a, b) => a < b ? a : b),
      closeTo(MotionAmounts.skeletonPulseLow, 0.05),
    );
    expect(seen.reduce((a, b) => a > b ? a : b), closeTo(1, 0.05));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('every block is at the same point of the pulse, whenever it '
      'was built', (tester) async {
    const later = Duration(milliseconds: 470);
    await pumpComponent(tester, const LateBlock(later: later));
    await tester.pump(later);
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(skeletonPulseLength ~/ 7);
      final now = pulses(tester);
      expect(now, hasLength(2));
      expect(now.last, closeTo(now.first, 1e-9));
    }
  });

  testWidgets('with Reduce Motion on it holds still at full opacity', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const SkeletonList(rows: 2),
      reduceMotion: true,
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 6; i++) {
      await tester.pump(skeletonPulseLength ~/ 6);
      expect(pulses(tester), everyElement(1));
    }
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('turning Reduce Motion on stops it where it is, at full', (
    tester,
  ) async {
    Widget skeleton({required bool still}) => Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: still),
        child: const SkeletonBlock(height: AppSizes.avatarSm),
      ),
    );
    await pumpComponent(tester, skeleton(still: false));
    await tester.pump(skeletonPulseLength ~/ 2);
    expect(pulses(tester).single, lessThan(1));
    await pumpComponent(tester, skeleton(still: true));
    expect(pulses(tester).single, 1);
    await tester.pumpAndSettle();
    expect(pulses(tester).single, 1);
  });

  for (final (name, skeleton, inList) in [
    // Crew's scrolls itself, so it is the page.
    ('Home', const HomeSkeleton(), true),
    ('Crew', const CrewSkeleton(), false),
  ]) {
    testWidgets('$name\'s skeleton from Sprint 1 pulses, every block in '
        'step', (tester) async {
      await pumpComponent(tester, skeleton, inList: inList);
      await tester.pump(LoadingTiming.quietFor);
      await tester.pump(skeletonPulseLength ~/ 3);
      final now = pulses(tester);
      expect(now.length, greaterThan(2));
      expect(now.first, lessThan(1));
      expect(now, everyElement(closeTo(now.first, 1e-9)));
    });
  }
}
