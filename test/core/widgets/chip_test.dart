import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

void main() {
  testWidgets('each status has its tint and ink', (tester) async {
    await pumpComponent(
      tester,
      const Wrap(
        children: [
          AppChip(label: 'Going', tone: AppChipTone.positive, showCheck: true),
          AppChip(label: 'Maybe', tone: AppChipTone.pending),
          AppChip(label: 'Reply', tone: AppChipTone.needsYou),
          AppChip(label: 'Can’t go'),
        ],
      ),
    );
    expect(paintedIn(colors.mintTint), findsOneWidget);
    expect(inkOf(tester, 'Going'), colors.mintInk);
    expect(paintedIn(colors.sunnyTint), findsOneWidget);
    expect(inkOf(tester, 'Maybe'), colors.sunnyInk);
    expect(paintedIn(colors.coralTint), findsOneWidget);
    expect(inkOf(tester, 'Reply'), colors.coralInk);
    expect(paintedIn(colors.fill), findsOneWidget);
    expect(inkOf(tester, 'Can’t go'), colors.textMuted);
    // Your own Going differs by shape too.
    expect(find.byType(AppIcon), findsOneWidget);
  });

  testWidgets('standard and compact chips keep their minimum heights', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppChip(label: 'Going', tone: AppChipTone.positive),
          AppChip(label: 'Maybe', tone: AppChipTone.pending, compact: true),
        ],
      ),
    );
    final chips = find.byType(AppChip);
    expect(
      tester.getSize(chips.first).height,
      greaterThanOrEqualTo(AppSizes.chipMd),
    );
    expect(
      tester.getSize(chips.last).height,
      greaterThanOrEqualTo(AppSizes.chipSm),
    );
  });

  testWidgets('a tag is micro and uppercase', (tester) async {
    await pumpComponent(
      tester,
      const AppChip.tag(label: 'Birthday', tone: AppChipTone.pending),
    );
    final tag = tester.widget<Text>(find.text('BIRTHDAY'));
    expect(tag.style!.fontSize, AppTextStyles.micro.fontSize);
  });

  testWidgets('a tappable chip lays out at its own height and takes taps '
      'from the tap-min square around it', (tester) async {
    var opened = 0;
    await pumpComponent(
      tester,
      Align(
        alignment: AlignmentDirectional.centerStart,
        // Room around it: on its own, the square reaches as far as the
        // boxes around the chip do.
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.space4),
          child: AppChip(
            label: 'Reply',
            tone: AppChipTone.needsYou,
            compact: true,
            onTap: () => opened++,
          ),
        ),
      ),
    );
    final chip = tester.getRect(find.byType(AppChip));
    // As drawn: chip-sm tall, not tap-min (it would grow its card).
    expect(chip.height, closeTo(AppSizes.chipSm, 0.5));
    await tester.tap(find.text('Reply'));
    expect(opened, 1);
    // Just outside the pill, inside the tap-min square: still the chip.
    final slop = (AppSizes.tapMin - chip.height) / 2;
    await tester.tapAt(chip.topCenter - Offset(0, slop - 1));
    await tester.tapAt(chip.bottomCenter + Offset(0, slop - 1));
    expect(opened, 3);
    // Past the square: not the chip.
    await tester.tapAt(chip.topCenter - Offset(0, slop + 2));
    expect(opened, 3);
  });

  testWidgets("in a card, the chip's tap-min square reaches past a row "
      'shorter than it, and a tap past the square opens the card', (
    tester,
  ) async {
    var chipTaps = 0;
    var cardTaps = 0;
    await pumpComponent(
      tester,
      AppCard(
        onTap: () => cardTaps++,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.space4,
          children: [
            const Text('Words'),
            // A row as tall as the chip, as Up next's footer is.
            Row(
              key: const Key('row'),
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AppChip(
                  label: 'Going',
                  tone: AppChipTone.positive,
                  onTap: () => chipTaps++,
                ),
              ],
            ),
          ],
        ),
      ),
    );
    final chip = tester.getRect(find.byType(AppChip));
    final row = tester.getRect(find.byKey(const Key('row')));
    expect(chip.height, closeTo(AppSizes.chipMd, 0.5));
    expect(row.height, closeTo(chip.height, 0.5));
    final slop = (AppSizes.tapMin - chip.height) / 2;
    await tester.tapAt(chip.topCenter - Offset(0, slop - 1));
    await tester.tapAt(chip.bottomCenter + Offset(0, slop - 1));
    expect((chipTaps, cardTaps), (2, 0));
    await tester.tapAt(chip.topCenter - Offset(0, slop + 2));
    expect((chipTaps, cardTaps), (2, 1));
  });

  group('landing (Motion 5, "chip lands")', () {
    Future<AnimationController> pumpLanding(WidgetTester tester) async {
      final landing = AnimationController(
        vsync: const TestVSync(),
        duration: AppDurations.durationFast,
      );
      addTearDown(landing.dispose);
      await pumpComponent(
        tester,
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppChip(
            label: 'Going',
            tone: AppChipTone.positive,
            landing: landing,
          ),
        ),
      );
      return landing;
    }

    double pillScale(WidgetTester tester) {
      final pill = find.descendant(
        of: find.byType(AppChip),
        matching: find.byType(Transform),
      );
      return tester.widget<Transform>(pill).transform.entry(0, 0);
    }

    testWidgets('the pill grows from nothing while the words fade in, '
        'never scaled', (tester) async {
      final landing = await pumpLanding(tester);
      final words = find.text('Going');
      final fullSize = tester.getSize(words);
      expect(pillScale(tester), 0);
      expect(
        tester
            .widget<Opacity>(
              find.ancestor(of: words, matching: find.byType(Opacity)).first,
            )
            .opacity,
        0,
      );
      landing.value = 0.3;
      await tester.pump();
      expect(pillScale(tester), greaterThan(0));
      expect(tester.getSize(words), fullSize);
      // The pill's is the chip's one Transform, and the words aren't in
      // it.
      expect(
        find.descendant(
          of: find.byType(AppChip),
          matching: find.byType(Transform),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.descendant(
            of: find.byType(AppChip),
            matching: find.byType(Transform),
          ),
          matching: words,
        ),
        findsNothing,
      );
      landing.value = 1;
      await tester.pump();
      expect(pillScale(tester), closeTo(1, 0.001));
      expect(tester.getSize(words), fullSize);
    });

    testWidgets('the layout is full size from the start', (tester) async {
      final landing = await pumpLanding(tester);
      final before = tester.getSize(find.byType(AppChip));
      landing.value = 1;
      await tester.pump();
      expect(tester.getSize(find.byType(AppChip)), before);
    });
  });

  testWidgets('easesTone: a new tone eases its ground and ink over '
      'duration-fast', (tester) async {
    Future<void> show(AppChipTone tone) => pumpComponent(
      tester,
      AppChip(label: 'Going', tone: tone, easesTone: true),
    );
    await show(AppChipTone.positive);
    expect(paintedIn(colors.mintTint), findsOneWidget);
    await show(AppChipTone.pending);
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(paintedIn(colors.mintTint), findsNothing);
    expect(paintedIn(colors.sunnyTint), findsNothing);
    expect(inkOf(tester, 'Going'), isNot(colors.sunnyInk));
    await tester.pump(AppDurations.durationFast);
    expect(paintedIn(colors.sunnyTint), findsOneWidget);
    expect(inkOf(tester, 'Going'), colors.sunnyInk);
  });

  testWidgets('without easesTone a new tone shows at once', (tester) async {
    await pumpComponent(
      tester,
      const AppChip(label: 'Going', tone: AppChipTone.positive),
    );
    await pumpComponent(
      tester,
      const AppChip(label: 'Going', tone: AppChipTone.pending),
    );
    expect(paintedIn(colors.sunnyTint), findsOneWidget);
  });

  for (final (scale, bold) in [(1.0, false), (3.1, false), (2.0, true)]) {
    for (final (compact, check) in [(true, false), (false, true)]) {
      testWidgets('widthOf is the width the chip lays out at, at ${scale}x '
          'text${bold ? ' with Bold Text' : ''}, '
          '${compact ? 'compact' : 'standard with a check'} (16.7)', (
        tester,
      ) async {
        double? said;
        await pumpComponent(
          tester,
          Builder(
            builder: (context) {
              said = AppChip.widthOf(
                context,
                'Not this year',
                compact: compact,
                showCheck: check,
              );
              return Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppChip(
                  label: 'Not this year',
                  compact: compact,
                  showCheck: check,
                ),
              );
            },
          ),
          // Wide enough that no chip here is held to the screen.
          width: 2000,
          textScale: scale,
          boldText: bold,
        );
        expect(said, closeTo(tester.getSize(find.byType(AppChip)).width, 0.01));
      });
    }
  }
}
