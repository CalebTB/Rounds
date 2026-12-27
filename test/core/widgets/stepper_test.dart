// AppStepper (V2LookRepeatsCustom's Every): one step at a time, held
// between its bounds, heard as one adjustable control, and holding at the
// smallest phone and the largest text. On a sheet it is surface with the
// text boxes' 2px fill edge and fill buttons; on a page it keeps the
// hairline outline edge.
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'harness.dart';

class _Held extends StatefulWidget {
  const _Held({this.max, this.start = 3});

  final int? max;
  final int start;

  @override
  State<_Held> createState() => _HeldState();
}

class _HeldState extends State<_Held> {
  late int value = widget.start;

  @override
  Widget build(BuildContext context) => AppStepper(
    label: 'Every',
    value: value,
    min: 1,
    max: widget.max,
    fewerLabel: 'One fewer',
    moreLabel: 'One more',
    onChanged: (next) => setState(() => value = next),
  );
}

int valueOf(WidgetTester tester) =>
    tester.widget<AppStepper>(find.byType(AppStepper)).value;

Future<void> tapButton(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRoboto);

  testWidgets('plus and minus step by one and stop at the bounds', (
    tester,
  ) async {
    await pumpComponent(tester, const _Held(max: 4));
    await tapButton(tester, 'One more');
    expect(valueOf(tester), 4);
    final plus = tester.widget<AppIconButton>(
      find.byWidgetPredicate(
        (widget) => widget is AppIconButton && widget.icon == AppIcons.plus,
      ),
    );
    expect(plus.onPressed, isNull);
    await tapButton(tester, 'One fewer');
    await tapButton(tester, 'One fewer');
    await tapButton(tester, 'One fewer');
    expect(valueOf(tester), 1);
    final minus = tester.widget<AppIconButton>(
      find.byWidgetPredicate(
        (widget) => widget is AppIconButton && widget.icon == AppIcons.minus,
      ),
    );
    expect(minus.onPressed, isNull);
  });

  BoxDecoration boxOf(WidgetTester tester) =>
      tester
              .widget<DecoratedBox>(
                find
                    .descendant(
                      of: find.byType(AppStepper),
                      matching: find.byType(DecoratedBox),
                    )
                    .first,
              )
              .decoration
          as BoxDecoration;

  Iterable<AppIconButton> buttonsOf(WidgetTester tester) =>
      tester.widgetList<AppIconButton>(
        find.descendant(
          of: find.byType(AppStepper),
          matching: find.byType(AppIconButton),
        ),
      );

  /// The ground each button's circle is painted on.
  List<Color?> circlesOf(WidgetTester tester) => tester
      .widgetList<DecoratedBox>(
        find.descendant(
          of: find.byType(AppIconButton),
          matching: find.byType(DecoratedBox),
        ),
      )
      .map((box) => box.decoration as BoxDecoration)
      .where((decoration) => decoration.shape == BoxShape.circle)
      .map((decoration) => decoration.color)
      .toList();

  testWidgets('on a sheet it is surface with the 2px fill edge, and its '
      'buttons are fill', (tester) async {
    await pumpComponent(tester, const _Held(max: 4));
    final box = boxOf(tester);
    expect(box.color, colors.surface);
    final edge = (box.border! as Border).top;
    expect(edge.color, colors.fill);
    expect(edge.width, Hairlines.ring);
    expect(box.borderRadius, BorderRadius.circular(AppRadii.radiusMd));
    expect(buttonsOf(tester), hasLength(2));
    expect(circlesOf(tester), [colors.fill, colors.fill]);
  });

  testWidgets('on a page it keeps the hairline outline edge, as the event '
      "page's Bringing anyone? has it", (tester) async {
    await pumpComponent(
      tester,
      AppStepper(
        onPage: true,
        label: 'Bringing anyone?',
        value: 0,
        min: 0,
        fewerLabel: 'One fewer',
        moreLabel: 'One more',
        onChanged: (_) {},
      ),
    );
    final box = boxOf(tester);
    expect(box.color, colors.surface);
    final edge = (box.border! as Border).top;
    expect(edge.color, colors.outline);
    expect(edge.width, const BorderSide().width);
    expect(circlesOf(tester), [colors.fill, colors.fill]);
  });

  testWidgets('with no top, plus always can', (tester) async {
    await pumpComponent(tester, const _Held(start: 40));
    await tapButton(tester, 'One more');
    expect(valueOf(tester), 41);
  });

  testWidgets('a screen reader hears one adjustable control', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpComponent(tester, const _Held(max: 12));
    final node = tester.getSemantics(find.byType(AppStepper));
    expect(node.label, 'Every');
    expect(node.value, '3');
    expect(node.getSemanticsData().hasAction(SemanticsAction.increase), isTrue);
    expect(node.getSemanticsData().hasAction(SemanticsAction.decrease), isTrue);
    semantics.dispose();
  });

  for (final width in [smallPhone, largePhone]) {
    for (final scale in [1.0, 2.0, 3.1]) {
      testWidgets('holds at $width wide at ${scale}x text', (tester) async {
        await pumpComponent(
          tester,
          const _Held(max: 12, start: 12),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        await expectReachable(tester, find.bySemanticsLabel('One more'));
        await expectReachable(tester, find.bySemanticsLabel('One fewer'));
        expectNoBrokenWords(tester);
      });
    }
  }
}
