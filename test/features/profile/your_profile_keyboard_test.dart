// Your profile's keyboard: the right keyboard and autofill hint on each
// field, and the next key moving on field by field, through the month
// list, to the year's done key, which saves; on iPhone, from the name to
// the date wheel (decision 31). And Motion 15 with Reduce Motion on.
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPicker;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';

import '../../support/app_harness.dart';
import '../../support/wheels.dart';
import 'profile_screen_support.dart';

TextField textFieldIn(WidgetTester tester, Finder field) =>
    tester.widget<TextField>(
      find.descendant(of: field, matching: find.byType(TextField)),
    );

void main() {
  testWidgets('each field has its keyboard, autofill hint and key', (
    tester,
  ) async {
    await pumpYourProfile(tester);
    final name = textFieldIn(tester, nameField);
    // The text keyboard: iPhone's name keyboard (TextInputType.name) is the
    // name-and-phone pad, which can't capitalise words.
    expect(name.keyboardType, TextInputType.text);
    expect(name.autofillHints, [AutofillHints.givenName]);
    expect(name.textCapitalization, TextCapitalization.words);
    expect(name.autocorrect, isFalse, reason: 'an unusual name stays as typed');
    expect(name.textInputAction, TextInputAction.next);

    final day = textFieldIn(tester, dayField);
    expect(day.keyboardType, TextInputType.number);
    expect(day.autofillHints, [AutofillHints.birthdayDay]);
    expect(day.textInputAction, TextInputAction.next);

    final year = textFieldIn(tester, yearField);
    expect(year.keyboardType, TextInputType.number);
    expect(year.autofillHints, [AutofillHints.birthdayYear]);
    expect(year.textInputAction, TextInputAction.done);
  });

  testWidgets('on Android: next opens the month menu, a pick moves to Day, '
      'next moves to Year, and done saves', (tester) async {
    final profiles = await pumpYourProfile(tester);
    await type(tester, nameField, 'Caleb');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(hasFocus(tester, nameField), isFalse);
    expect(find.byType(PopupMenuItem<int>), findsNWidgets(12));

    await tester.tap(find.text('March').last);
    await tester.pumpAndSettle();
    expect(find.text('March'), findsOneWidget);
    expect(hasFocus(tester, dayField), isTrue);

    await type(tester, dayField, '9');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(hasFocus(tester, yearField), isTrue);

    await type(tester, yearField, '1990');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(profiles.saved.single.profile.birthYear, 1990);
    expect(find.byType(JoinOrStartScreen), findsOneWidget);
  });

  testWidgets('closing the month menu without a pick leaves the day alone', (
    tester,
  ) async {
    await pumpYourProfile(tester);
    await type(tester, nameField, 'Caleb');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(find.byType(PopupMenuItem<int>), findsNothing);
    expect(hasFocus(tester, dayField), isFalse);
  });

  testWidgets('on iPhone: next opens the date wheel at Month, the keyboard '
      'goes down, and Done fills in the birthday (decision 31)', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpYourProfile(tester);
    await type(tester, nameField, 'Caleb');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoPicker), findsNWidgets(3));
    expect(hasFocus(tester, nameField), isFalse);
    expect(
      tester.getSemantics(wheelColumn(strings.wheelMonthLabel)),
      isSemantics(isFocused: true),
    );

    await tester.tap(find.text(strings.monthPickerDone));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoPicker), findsNothing);
    expect(valueIn(tester, monthPicker), 'January');
    expect(valueIn(tester, dayPicker), '1');
    expect(valueIn(tester, yearPicker), isNull);
    expect(find.byType(EditableText), findsOneWidget, reason: 'the name only');
    semantics.dispose();
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a failed Continue shakes the birthday once (Motion 15)', (
    tester,
  ) async {
    await pumpYourProfile(tester);
    await type(tester, nameField, 'Caleb');
    await tester.tap(continueButton);
    expect(await mostSideways(tester), greaterThan(0));
    await tester.pumpAndSettle();
    expect(sideways(tester), 0);

    // Again with the same line: it shakes again.
    await tester.tap(continueButton);
    expect(await mostSideways(tester), greaterThan(0));
  });

  testWidgets('with Reduce Motion on, the error only fades in: nothing '
      'shakes', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpYourProfile(tester);
    await type(tester, nameField, 'Caleb');
    await tester.tap(continueButton);
    expect(await mostSideways(tester), 0);
    await tester.pumpAndSettle();
    expect(find.text(strings.profileMonthMissing), findsOneWidget);
  });
}
