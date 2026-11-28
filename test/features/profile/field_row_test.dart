// FieldRow: fields side by side in their shares when each has room, else
// the first alone and the rest together, else one per line.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/profile/field_row.dart';

import '../../core/widgets/harness.dart';

const _gap = 10.0;
const _width = 400.0;

/// A field that needs at least [least] wide and is [tall] tall, with a
/// ground, so taps land on it.
Widget _field(String name, double least, {double tall = 50}) => ColoredBox(
  key: ValueKey(name),
  color: colors.surface,
  child: ConstrainedBox(
    constraints: BoxConstraints(minWidth: least, minHeight: tall),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  List<double> least, {
  TextDirection direction = TextDirection.ltr,
}) {
  return pumpComponent(
    tester,
    Directionality(
      textDirection: direction,
      child: FieldRow(
        weights: const [2, 1, 1],
        gap: _gap,
        children: [
          _field('a', least[0]),
          _field('b', least[1], tall: 60),
          _field('c', least[2]),
        ],
      ),
    ),
    width: _width,
    margins: false,
  );
}

Rect _rect(WidgetTester tester, String name) =>
    tester.getRect(find.byKey(ValueKey(name)));

void main() {
  testWidgets('side by side in their shares when every field fits', (
    tester,
  ) async {
    await _pump(tester, [100, 90, 90]);
    // 380 left after the gaps: 190, 95 and 95.
    expect(_rect(tester, 'a'), const Rect.fromLTWH(0, 0, 190, 50));
    expect(_rect(tester, 'b'), const Rect.fromLTWH(200, 0, 95, 60));
    expect(_rect(tester, 'c'), const Rect.fromLTWH(305, 0, 95, 50));
    expect(tester.getSize(find.byType(FieldRow)).height, 60);
  });

  testWidgets('the first alone and the rest together when one doesn\'t fit', (
    tester,
  ) async {
    await _pump(tester, [100, 100, 90]);
    expect(_rect(tester, 'a'), const Rect.fromLTWH(0, 0, 400, 50));
    // 390 left after the gap: 195 each.
    expect(_rect(tester, 'b'), const Rect.fromLTWH(0, 60, 195, 60));
    expect(_rect(tester, 'c'), const Rect.fromLTWH(205, 60, 195, 50));
    expect(tester.getSize(find.byType(FieldRow)).height, 120);
  });

  testWidgets('one per line when even that is too tight', (tester) async {
    await _pump(tester, [100, 300, 100]);
    expect(_rect(tester, 'a'), const Rect.fromLTWH(0, 0, 400, 50));
    expect(_rect(tester, 'b'), const Rect.fromLTWH(0, 60, 400, 60));
    expect(_rect(tester, 'c'), const Rect.fromLTWH(0, 130, 400, 50));
    expect(tester.getSize(find.byType(FieldRow)).height, 180);
  });

  testWidgets('right to left, the first field is on the right', (tester) async {
    await _pump(tester, [100, 90, 90], direction: TextDirection.rtl);
    expect(_rect(tester, 'a'), const Rect.fromLTWH(210, 0, 190, 50));
    expect(_rect(tester, 'c'), const Rect.fromLTWH(0, 0, 95, 50));
  });

  testWidgets('taps reach the fields on every line', (tester) async {
    await _pump(tester, [100, 300, 100]);
    for (final name in ['a', 'b', 'c']) {
      expect(find.byKey(ValueKey(name)).hitTestable(), findsOneWidget);
    }
  });

  testWidgets('its intrinsic sizes follow the same lines', (tester) async {
    await _pump(tester, [100, 100, 90]);
    final row = tester.renderObject<RenderBox>(find.byType(FieldRow));
    expect(row.getMinIntrinsicWidth(double.infinity), 100);
    expect(row.getMaxIntrinsicWidth(double.infinity), 100 + 100 + 90 + 20);
    expect(row.getMinIntrinsicHeight(_width), 120);
    expect(
      row.getDryLayout(const BoxConstraints(maxWidth: _width)).height,
      120,
    );
  });
}
