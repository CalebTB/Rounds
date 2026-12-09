import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/groups/selector/group_selector_pill.dart';

/// Whether [element] is inside the group selector's pill, whose group name
/// is one line in the top bar, cut short with an ellipsis by design
/// (V2SelectorHome). It is on every tab with one group or more since
/// Caleb's Dec 8 change; `group_selector_sizes_test.dart` checks the pill
/// and the bar, so the screens' word checks pass over it.
bool inGroupSelector(Element element) {
  var inside = false;
  element.visitAncestorElements((ancestor) {
    inside = ancestor.widget is GroupSelectorPill;
    return !inside;
  });
  return inside;
}

/// [text] anywhere but in the group selector, whose pill shows the
/// group's name on every tab (Caleb, Dec 8), so a page's own copy of the
/// name is found once.
Finder textOutsideSelector(String text) => find.byElementPredicate(
  (element) =>
      element.widget is Text &&
      (element.widget as Text).data == text &&
      !inGroupSelector(element),
  description: '"$text" outside the group selector',
);

/// Home's top bar holds the group selector, with one group or more (Caleb,
/// Dec 8): on screen whole, and tappable. Its group name is cut short with
/// an ellipsis by design (V2SelectorHome), so its words aren't checked
/// whole here; `group_selector_sizes_test.dart` checks the pill and the bar.
void expectSelectorReachable(WidgetTester tester) {
  final pill = find.byType(GroupSelectorPill);
  expect(pill.hitTestable(), findsOneWidget);
  final screen =
      Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
  expect(screen.contains(tester.getTopLeft(pill)), isTrue);
  expect(screen.contains(tester.getBottomRight(pill)), isTrue);
}
