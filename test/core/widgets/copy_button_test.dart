import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

/// What reached the phone's clipboard and haptics.
class PhoneCalls {
  PhoneCalls(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  final copied = <String>[];
  final haptics = <Object?>[];
}

double faceOpacity(WidgetTester tester, String words) => tester
    .widget<AnimatedOpacity>(
      find.ancestor(
        of: find.text(words),
        matching: find.byType(AnimatedOpacity),
      ),
    )
    .opacity;

Color? groundOf(WidgetTester tester) {
  final box = tester.widget<AnimatedContainer>(
    find.descendant(
      of: find.byType(CopyButton),
      matching: find.byType(AnimatedContainer),
    ),
  );
  return (box.decoration as BoxDecoration?)?.color;
}

void main() {
  testWidgets('at rest: the small fill pill "Copy"', (tester) async {
    await pumpComponent(
      tester,
      const Center(child: CopyButton(text: 'K7Q2XM')),
    );
    expect(groundOf(tester), colors.fill);
    expect(faceOpacity(tester, 'Copy'), 1);
    expect(faceOpacity(tester, 'Copied'), 0);
    expect(inkOf(tester, 'Copy'), colors.text);
    final pill = tester.getSize(
      find.descendant(
        of: find.byType(CopyButton),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(pill.height, greaterThanOrEqualTo(AppSizes.buttonSm));
    expect(
      tester.getSize(find.byType(CopyButton)).height,
      greaterThanOrEqualTo(AppSizes.tapMin),
    );
  });

  for (final scale in [1.0, 2.0, 3.1]) {
    testWidgets('it is as tall as a small button at ${scale}x text: no '
        'padding above or below its label, as the board draws both', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CopyButton(text: 'K7Q2XM'),
            AppButton(
              label: 'Copy',
              size: AppButtonSize.small,
              tone: AppButtonTone.secondary,
              onPressed: () {},
            ),
          ],
        ),
        textScale: scale,
      );
      final copy = tester.getSize(
        find.descendant(
          of: find.byType(CopyButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final small = tester.getSize(
        find
            .descendant(
              of: find.byType(AppButton),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(copy.height, moreOrLessEquals(small.height));
    });
  }

  testWidgets('a tap copies with a haptic, goes mint with "Copied", then '
      'quietly resets', (tester) async {
    final phone = PhoneCalls(tester);
    await pumpComponent(
      tester,
      const Center(child: CopyButton(text: 'K7Q2XM')),
    );
    final width = tester.getSize(find.byType(CopyButton)).width;

    await tester.tap(find.byType(CopyButton));
    await tester.pump();
    expect(phone.copied, ['K7Q2XM']);
    expect(phone.haptics, isNotEmpty);

    // Half way: the check pops and "Copied" rises; nothing changes size.
    await tester.pump(AppDurations.durationFast ~/ 2);
    final check = tester.widget<AnimatedScale>(
      find
          .ancestor(
            of: find.byType(AppIcon),
            matching: find.byType(AnimatedScale),
          )
          .first,
    );
    expect(check.scale, 1);
    expect(check.curve, AppEasing.easePop);
    final words = tester.widget<Text>(find.text('Copied'));
    expect(words.style!.fontSize, AppTextStyles.label.fontSize);

    await tester.pump(AppDurations.durationFast);
    expect(groundOf(tester), colors.mintTint);
    expect(inkOf(tester, 'Copied'), colors.mintInk);
    expect(faceOpacity(tester, 'Copied'), 1);
    expect(faceOpacity(tester, 'Copy'), 0);
    expect(tester.getSize(find.byType(CopyButton)).width, width);

    await tester.pump(CopyTiming.copiedFor);
    await tester.pumpAndSettle();
    expect(groundOf(tester), colors.fill);
    expect(faceOpacity(tester, 'Copy'), 1);
    expect(faceOpacity(tester, 'Copied'), 0);
    expect(tester.getSize(find.byType(CopyButton)).width, width);
  });

  testWidgets('a screen reader hears its label, then "Copied"', (tester) async {
    PhoneCalls(tester);
    final semantics = tester.ensureSemantics();
    await pumpComponent(
      tester,
      const Center(
        child: CopyButton(text: 'K7Q2XM', semanticLabel: 'Copy the code'),
      ),
    );
    expect(find.bySemanticsLabel('Copy the code'), findsOneWidget);
    await tester.tap(find.byType(CopyButton));
    await tester.pump();
    expect(find.bySemanticsLabel('Copied'), findsOneWidget);
    await tester.pump(CopyTiming.copiedFor);
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('with Reduce Motion on the faces only crossfade', (tester) async {
    PhoneCalls(tester);
    await pumpComponent(
      tester,
      const Center(child: CopyButton(text: 'K7Q2XM')),
      reduceMotion: true,
    );
    await tester.tap(find.byType(CopyButton));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    final check = tester.widget<AnimatedScale>(
      find
          .ancestor(
            of: find.byType(AppIcon),
            matching: find.byType(AnimatedScale),
          )
          .first,
    );
    expect(check.scale, 1, reason: 'nothing scales');
    final rise = tester.widget<Transform>(
      find
          .ancestor(of: find.text('Copied'), matching: find.byType(Transform))
          .first,
    );
    expect(rise.transform.getTranslation().y, 0, reason: 'nothing moves');
    await tester.pump(CopyTiming.copiedFor);
    await tester.pumpAndSettle();
  });

  for (final width in [smallPhone, largePhone]) {
    testWidgets('holds at $width wide and the largest text', (tester) async {
      PhoneCalls(tester);
      await pumpComponent(
        tester,
        const Row(
          children: [
            Expanded(child: Text('Code')),
            CopyButton(text: 'K7Q2XM'),
          ],
        ),
        width: width,
        textScale: largestText,
      );
      await tester.tap(find.byType(CopyButton));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pump(CopyTiming.copiedFor);
      await tester.pumpAndSettle();
    });
  }
}
