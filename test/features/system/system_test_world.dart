import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/reachable.dart';
import '../sign_in/sign_in_test_world.dart' show bringIn;

/// The button whose label is [label] on [screen], found by its label since
/// a button lays out its resting and working faces together.
Finder buttonOn(Type screen, String label) => find.descendant(
  of: find.byType(screen),
  matching: find.byWidgetPredicate(
    (widget) => widget is AppButton && widget.label == label,
  ),
);

/// [text] on [screen].
Finder textOn(Type screen, String text) =>
    find.descendant(of: find.byType(screen), matching: find.text(text));

/// Checks the bar's lockup, each of [lines] and the [button] can be
/// reached, the button seen whole, and no word on screen broken.
Future<void> expectHolds(
  WidgetTester tester,
  Type screen, {
  required List<String> lines,
  required String button,
}) async {
  expect(tester.takeException(), isNull);
  await expectReachable(tester, find.byType(BrandLockup), tappable: false);
  for (final line in lines) {
    await bringIn(tester, textOn(screen, line), screen);
    await expectReachable(tester, textOn(screen, line), tappable: false);
  }
  await bringIn(tester, buttonOn(screen, button), screen);
  await expectReachable(tester, buttonOn(screen, button), whole: true);
  expectNoBrokenWords(tester);
  expect(tester.takeException(), isNull);
}
