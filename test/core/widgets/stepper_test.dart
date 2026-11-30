// AppStepper (MvpCreateRepeatsCustom's Every): one step at a time, held
// between its bounds, heard as one adjustable control, and holding at the
// smallest phone and the largest text.
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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
    expect(minus.raised, isTrue);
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
