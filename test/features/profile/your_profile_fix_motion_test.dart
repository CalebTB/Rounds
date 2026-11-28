// Your profile and Motion 15: a shake comes from a failed Continue, or an
// error appearing as a field is left. Fixing something never shakes the
// fields, and a key or a pick never puts up a new error (TextField README).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_harness.dart';
import 'profile_screen_support.dart';

/// Opens the month list and taps [month], leaving the frames after the
/// pick for the test to watch.
Future<void> tapMonth(WidgetTester tester, String month) async {
  await tester.ensureVisible(monthField);
  await tester.pumpAndSettle();
  await tester.tap(monthField);
  await tester.pumpAndSettle();
  await tester.tap(find.text(month).last);
}

void main() {
  testWidgets('after a failed Continue, picking the month moves the line on '
      'to the day without a shake', (tester) async {
    await pumpYourProfile(tester);
    await type(tester, nameField, 'Caleb');
    await pressContinue(tester);
    expect(find.text(strings.profileMonthMissing), findsOneWidget);

    await tapMonth(tester, 'March');
    expect(await mostSideways(tester), 0);
    await tester.pumpAndSettle();
    expect(find.text(strings.profileMonthMissing), findsNothing);
    expect(find.text(strings.profileDayMissing), findsOneWidget);
  });

  testWidgets('a pick that leaves the day wrong rewords its line, without a '
      'shake', (tester) async {
    await pumpYourProfile(tester);
    await type(tester, dayField, '45');
    await leaveField(tester);
    expect(find.text(strings.profileDayNotValid(31)), findsOneWidget);

    await tapMonth(tester, 'April');
    expect(await mostSideways(tester), 0);
    await tester.pumpAndSettle();
    expect(find.text(strings.profileDayNotValid(30)), findsOneWidget);
  });

  testWidgets('emptying a day that shows an error, to type it again, clears '
      'the error: no shake and no new line', (tester) async {
    await pumpYourProfile(tester);
    await type(tester, dayField, '45');
    await leaveField(tester);
    expect(find.text(strings.profileDayNotValid(31)), findsOneWidget);

    await tester.enterText(editableIn(dayField), '');
    expect(await mostSideways(tester), 0);
    await tester.pumpAndSettle();
    expect(find.text(strings.profileDayNotValid(31)), findsNothing);
    expect(find.text(strings.profileDayMissing), findsNothing);
    expect(find.text(strings.profileYearNote), findsOneWidget);
  });

  testWidgets('a year edited through one that can\'t be a birth year brings '
      'no shake and no new line until it is left', (tester) async {
    await pumpYourProfile(tester);
    await pickMonth(tester, 'February');
    await type(tester, dayField, '29');
    await type(tester, yearField, '2001');
    await leaveField(tester);
    expect(find.text(strings.profileDayNotInYear(2001)), findsOneWidget);

    final notAYear = strings.profileYearNotPlausible(1900, testToday.year);
    await tester.enterText(editableIn(yearField), '200');
    expect(await mostSideways(tester), 0);
    await tester.pumpAndSettle();
    expect(find.text(notAYear), findsNothing);
    expect(find.text(strings.profileYearNote), findsOneWidget);

    // Leaving it is a check: the error appears, and shakes as it does.
    FocusManager.instance.primaryFocus?.unfocus();
    expect(await mostSideways(tester), greaterThan(0));
    await tester.pumpAndSettle();
    expect(find.text(notAYear), findsOneWidget);
  });

  testWidgets('a name that shows an error doesn\'t shake as it is fixed', (
    tester,
  ) async {
    await pumpYourProfile(tester);
    await pressContinue(tester);
    expect(find.text(strings.profileFirstNameMissing), findsOneWidget);
    await tester.enterText(editableIn(nameField), 'C');
    expect(await mostSideways(tester, field: editableIn(nameField)), 0);
    await tester.pumpAndSettle();
    expect(find.text(strings.profileFirstNameMissing), findsNothing);
  });
}
