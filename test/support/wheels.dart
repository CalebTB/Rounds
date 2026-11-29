import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPicker;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/wheels/wheel_column.dart';

/// The open wheel's column a screen reader calls [label].
Finder wheelColumn(String label) => find.byWidgetPredicate(
  (widget) => widget is WheelColumn && widget.label == label,
);

WheelColumn columnOf(WidgetTester tester, String label) =>
    tester.widget<WheelColumn>(wheelColumn(label));

/// What [label]'s rows say to a screen reader, top to bottom.
List<String> rowsOf(WidgetTester tester, String label) => [
  for (final row in columnOf(tester, label).rows) row.said,
];

/// What [label]'s rows show, top to bottom.
List<String> shownIn(WidgetTester tester, String label) => [
  for (final row in columnOf(tester, label).rows) row.shown,
];

/// The row [label] has picked, as a screen reader says it.
String pickedIn(WidgetTester tester, String label) {
  final column = columnOf(tester, label);
  return column.rows[column.selected].said;
}

/// The open wheel's columns, left to right, by their labels.
List<String> columnOrder(WidgetTester tester) {
  final columns = find.byType(WheelColumn).evaluate().toList()
    ..sort(
      (a, b) => tester
          .getTopLeft(find.byElementPredicate((e) => e == a))
          .dx
          .compareTo(
            tester.getTopLeft(find.byElementPredicate((e) => e == b)).dx,
          ),
    );
  return [for (final column in columns) (column.widget as WheelColumn).label];
}

/// The wheel inside the column [label].
Finder wheelIn(String label) => find.descendant(
  of: wheelColumn(label),
  matching: find.byType(CupertinoPicker),
);

/// Turns [label] [rows] rows on with a finger (back with a negative
/// count), and lets it settle.
Future<void> turn(WidgetTester tester, String label, int rows) async {
  final wheel = wheelIn(label);
  final row = tester.widget<CupertinoPicker>(wheel).itemExtent;
  await tester.drag(wheel, Offset(0, -row * rows));
  await tester.pumpAndSettle();
}

/// Turns [label] to the row a screen reader hears as [said].
Future<void> turnTo(WidgetTester tester, String label, String said) async {
  final index = rowsOf(tester, label).indexOf(said);
  expect(index, isNot(-1), reason: '$label has no row "$said"');
  await turn(tester, label, index - columnOf(tester, label).selected);
  expect(pickedIn(tester, label), said);
}
