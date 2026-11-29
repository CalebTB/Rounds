import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/text_field/field_label.dart';
import 'package:rounds/core/widgets/widgets.dart';

import 'harness.dart';

/// The colour the field's ring is on its way to, as it changes in
/// `durationFast`: the inner of the box's two colour tweens (the outer is
/// its ground).
Color ringOf(WidgetTester tester) => tester
    .widgetList<KeptTween<Color?>>(
      find.byWidgetPredicate((widget) => widget is KeptTween<Color?>),
    )
    .last
    .tween
    .end!;

bool floated(WidgetTester tester) {
  final faces = tester.widgetList<FieldLabelFace>(find.byType(FieldLabelFace));
  return faces.first.shown;
}

void main() {
  testWidgets('at rest: surface, a fill ring and the label in the middle', (
    tester,
  ) async {
    await pumpComponent(tester, const AppTextField(label: 'Event name'));
    expect(paintedIn(colors.surface), findsWidgets);
    expect(ringOf(tester), colors.fill);
    expect(floated(tester), isFalse);
    expect(
      tester.getSize(fieldBoxFinder).height,
      greaterThanOrEqualTo(AppSizes.fieldMin),
    );
  });

  testWidgets('focused: a plum ring and the label floats', (tester) async {
    await pumpComponent(tester, const AppTextField(label: 'Event name'));
    await tester.tap(find.byType(TextField));
    await tester.pump(AppDurations.durationFast);
    expect(ringOf(tester), colors.plum);
    expect(floated(tester), isTrue);
  });

  testWidgets('a value keeps the label floated after focus leaves', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'Jordan’s place');
    addTearDown(controller.dispose);
    await pumpComponent(
      tester,
      AppTextField(label: 'Where', controller: controller),
    );
    expect(floated(tester), isTrue);
  });

  testWidgets('an error: a danger ring and the line under it', (tester) async {
    await pumpComponent(
      tester,
      const AppTextField(
        label: 'Email',
        helperText: 'We send the code here.',
        errorText: 'That email is missing the part after the @.',
      ),
    );
    expect(ringOf(tester), colors.danger);
    expect(
      inkOf(tester, 'That email is missing the part after the @.'),
      colors.danger,
    );
    expect(find.text('We send the code here.'), findsNothing);
  });

  testWidgets('disabled: a fill ground and the helper says why', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      const AppTextField(
        label: 'Group',
        enabled: false,
        helperText: 'Events go to the group you’re in.',
      ),
    );
    expect(paintedIn(colors.fill), findsOneWidget);
    expect(
      inkOf(tester, 'Events go to the group you’re in.'),
      colors.textMuted,
    );
  });

  testWidgets('the label never changes size: it crossfades two faces', (
    tester,
  ) async {
    await pumpComponent(tester, const AppTextField(label: 'Event name'));
    final before = tester
        .widgetList<Text>(find.text('Event name'))
        .map((text) => text.style!.fontSize)
        .toList();
    await tester.tap(find.byType(TextField));
    await tester.pump(AppDurations.durationFast ~/ 2);
    final during = tester
        .widgetList<Text>(find.text('Event name'))
        .map((text) => text.style!.fontSize)
        .toList();
    expect(during, before);
    expect(find.byType(KeptScale), findsNothing);
  });

  for (final width in [smallPhone, largePhone]) {
    testWidgets('nothing overflows at $width wide and the largest text', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        const AppTextField(
          label: 'Event name',
          errorText: 'Give the event a name so people know what it is.',
        ),
        width: width,
        textScale: largestText,
      );
      await tester.tap(find.byType(TextField));
      await tester.pump(AppDurations.durationFast);
      expect(tester.takeException(), isNull);
    });
  }
}

/// The field's box: the one with the ring drawn over it.
final Finder fieldBoxFinder = find.byWidgetPredicate(
  (widget) => widget is Container && widget.foregroundDecoration != null,
);
