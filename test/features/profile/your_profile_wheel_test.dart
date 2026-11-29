// Your profile on iPhone (Sprint 1, decision 31): Month, Day and Year stay
// three fields, as MvpProfile draws them, and each opens the date wheel at
// its column. The three fill in as it turns, nothing is typed, and
// Continue saves what the wheel picked. The year note, the error line, the
// rings and Motion 15's shake still work.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/core/widgets/wheels/wheel_column.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';
import 'package:rounds/features/profile/profile_draft.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/wheels.dart';
import 'profile_screen_support.dart';

const AppColors colors = AppColors.light;
final iPhone = TargetPlatformVariant.only(TargetPlatform.iOS);

String get month => strings.wheelMonthLabel;
String get day => strings.wheelDayLabel;
String get year => strings.wheelYearLabel;

/// Opens the wheel from [field] and turns it to [monthName], [dayNumber]
/// and [yearNumber] ("No year" when null), then taps Done.
Future<void> pickOnWheel(
  WidgetTester tester, {
  required String monthName,
  required int dayNumber,
  int? yearNumber,
  Finder? field,
}) async {
  await openWheel(tester, field);
  await turnTo(tester, month, monthName);
  await turnTo(tester, day, '$dayNumber');
  await turnTo(tester, year, yearNumber?.toString() ?? strings.wheelNoYear);
  await tester.tap(find.text(strings.monthPickerDone));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRobotoAsIphoneFont);

  testWidgets('Month, Day and Year are three fields that pick, side by '
      'side as the board draws them; none is typed', (tester) async {
    await pumpYourProfile(tester);
    expect(find.byType(AppPickerField), findsNWidgets(3));
    expect(find.byType(AppMonthField), findsNothing);
    expect(find.byType(EditableText), findsOneWidget, reason: 'the name only');
    final m = tester.getRect(monthPicker);
    final d = tester.getRect(dayPicker);
    final y = tester.getRect(yearPicker);
    expect(d.top, m.top);
    expect(y.top, m.top);
    expect(m.width / d.width, moreOrLessEquals(2));
    expect(y.width / d.width, moreOrLessEquals(1.4));
    for (final field in [monthPicker, dayPicker, yearPicker]) {
      expect(valueIn(tester, field), isNull);
    }
    expect(find.text(strings.profileYearNote), findsOneWidget);
  }, variant: iPhone);

  testWidgets('tapping Day opens the wheel at Day, and the three fill in as '
      'it turns', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpYourProfile(tester);
    await openWheel(tester, dayPicker);
    expect(find.byType(WheelColumn), findsNWidgets(3));
    expect(tester.getSemantics(wheelColumn(day)), isSemantics(isFocused: true));
    expect(
      tester.getSemantics(wheelColumn(month)),
      isSemantics(isFocused: false),
    );
    // While it is open the three are one entry, ringed in plum.
    for (final field in [monthPicker, dayPicker, yearPicker]) {
      expect(ringOf(tester, field), colors.plum);
    }

    await turnTo(tester, month, 'March');
    expect(valueIn(tester, monthPicker), 'March');
    expect(valueIn(tester, dayPicker), '1');
    expect(valueIn(tester, yearPicker), isNull);
    await turnTo(tester, day, '9');
    expect(valueIn(tester, dayPicker), '9');
    await turnTo(tester, year, '1990');
    expect(valueIn(tester, yearPicker), '1990');

    await tester.tap(find.text(strings.monthPickerDone));
    await tester.pumpAndSettle();
    expect(find.byType(WheelColumn), findsNothing);
    for (final field in [monthPicker, dayPicker, yearPicker]) {
      expect(ringOf(tester, field), colors.fill);
    }
    semantics.dispose();
  }, variant: iPhone);

  testWidgets('Month and Year each open it at their own column, on what is '
      'filled in', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpYourProfile(tester);
    await pickOnWheel(
      tester,
      monthName: 'July',
      dayNumber: 4,
      yearNumber: 1990,
    );
    for (final (field, column) in [(monthPicker, month), (yearPicker, year)]) {
      await openWheel(tester, field);
      expect(
        tester.getSemantics(wheelColumn(column)),
        isSemantics(isFocused: true),
        reason: column,
      );
      expect(pickedIn(tester, month), 'July');
      expect(pickedIn(tester, day), '4');
      expect(pickedIn(tester, year), '1990');
      await tester.tap(find.text(strings.monthPickerDone));
      await tester.pumpAndSettle();
    }
    semantics.dispose();
  }, variant: iPhone);

  testWidgets('the Year column runs from 1900 to this year on the clock, '
      'after "No year"', (tester) async {
    await pumpYourProfile(tester);
    await openWheel(tester, yearPicker);
    final years = rowsOf(tester, year);
    expect(years.first, strings.wheelNoYear);
    expect(years[1], '1900');
    expect(years.last, '${testToday.year}');
  }, variant: iPhone);

  group('Continue', () {
    testWidgets('saves the name and the month, day and year picked, then '
        'pushes Join', (tester) async {
      final profiles = await pumpYourProfile(tester);
      await type(tester, nameField, 'Caleb');
      await pickOnWheel(
        tester,
        monthName: 'March',
        dayNumber: 9,
        yearNumber: 1990,
      );
      await pressContinue(tester);
      expect(
        profiles.saved.single.profile,
        ProfileDraft(
          firstName: 'Caleb',
          birthMonth: 3,
          birthDay: 9,
          birthYear: 1990,
        ),
      );
      expect(find.byType(JoinOrStartScreen), findsOneWidget);
    }, variant: iPhone);

    testWidgets('with "No year" it saves no year', (tester) async {
      final profiles = await pumpYourProfile(tester);
      await type(tester, nameField, 'Caleb');
      await pickOnWheel(tester, monthName: 'March', dayNumber: 9);
      expect(valueIn(tester, yearPicker), isNull);
      await pressContinue(tester);
      expect(
        profiles.saved.single.profile,
        ProfileDraft(firstName: 'Caleb', birthMonth: 3, birthDay: 9),
      );
    }, variant: iPhone);

    testWidgets('February 29 with no year saves; a year that isn\'t a leap '
        'year moves the day to the 28th', (tester) async {
      final profiles = await pumpYourProfile(tester);
      await type(tester, nameField, 'Caleb');
      await openWheel(tester);
      await turnTo(tester, month, 'February');
      await turnTo(tester, day, '29');
      expect(valueIn(tester, dayPicker), '29');
      await turnTo(tester, year, '2001');
      expect(valueIn(tester, dayPicker), '28');
      expect(valueIn(tester, yearPicker), '2001');
      await turnTo(tester, year, strings.wheelNoYear);
      await turnTo(tester, day, '29');
      await tester.tap(find.text(strings.monthPickerDone));
      await tester.pumpAndSettle();
      await pressContinue(tester);
      expect(
        profiles.saved.single.profile,
        ProfileDraft(firstName: 'Caleb', birthMonth: 2, birthDay: 29),
      );
    }, variant: iPhone);

    testWidgets('with no birthday it says the month is missing, rings Month '
        'and Day and shakes them; the wheel\'s pick clears it', (tester) async {
      final profiles = await pumpYourProfile(tester);
      await type(tester, nameField, 'Caleb');
      await tester.tap(continueButton);
      expect(
        await mostSideways(tester, field: monthPicker),
        greaterThan(0),
        reason: 'Motion 15',
      );
      await tester.pumpAndSettle();
      expect(profiles.saved, isEmpty);
      expect(find.text(strings.profileMonthMissing), findsOneWidget);
      expect(find.text(strings.profileYearNote), findsNothing);
      expect(ringOf(tester, monthPicker), colors.danger);
      expect(ringOf(tester, dayPicker), colors.danger);
      expect(ringOf(tester, yearPicker), colors.fill, reason: 'optional');

      await pickOnWheel(tester, monthName: 'May', dayNumber: 2);
      expect(find.text(strings.profileMonthMissing), findsNothing);
      expect(find.text(strings.profileDayMissing), findsNothing);
      expect(find.text(strings.profileYearNote), findsOneWidget);
      expect(ringOf(tester, monthPicker), colors.fill);
      expect(ringOf(tester, dayPicker), colors.fill);
    }, variant: iPhone);
  });

  group('the wheel\'s bar', () {
    testWidgets('‹ closes it and goes back to the first name; › has no '
        'field after the birthday, so it is disabled', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpYourProfile(tester);
      await openWheel(tester);
      expect(
        tester.getSemantics(find.bySemanticsLabel(strings.wheelNextField)),
        isSemantics(isButton: true, isEnabled: false),
      );
      await tester.tap(find.bySemanticsLabel(strings.wheelPreviousField));
      await tester.pumpAndSettle();
      expect(find.byType(WheelColumn), findsNothing);
      expect(hasFocus(tester, nameField), isTrue);
      // Left unturned, an empty birthday stays empty (decision 18), so
      // Continue still asks for it.
      for (final field in [monthPicker, dayPicker, yearPicker]) {
        expect(valueIn(tester, field), isNull);
      }
      await type(tester, nameField, 'Caleb');
      await pressContinue(tester);
      expect(find.text(strings.profileMonthMissing), findsOneWidget);
      semantics.dispose();
    }, variant: iPhone);

    testWidgets('a birthday already filled in keeps itself through ‹ when '
        'the wheel isn\'t turned, and takes what was turned', (tester) async {
      await pumpYourProfile(tester);
      await pickOnWheel(tester, monthName: 'July', dayNumber: 4);
      await openWheel(tester, yearPicker);
      await tester.tap(find.bySemanticsLabel(strings.wheelPreviousField));
      await tester.pumpAndSettle();
      expect(valueIn(tester, monthPicker), 'July');
      expect(valueIn(tester, dayPicker), '4');
      expect(valueIn(tester, yearPicker), isNull);

      await openWheel(tester, dayPicker);
      await turnTo(tester, day, '5');
      await tester.tap(find.bySemanticsLabel(strings.wheelPreviousField));
      await tester.pumpAndSettle();
      expect(valueIn(tester, dayPicker), '5');
    }, variant: iPhone);
  });

  testWidgets('a screen reader hears each birthday field as a button with '
      'its label and what is picked', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpYourProfile(tester);
    await pickOnWheel(
      tester,
      monthName: 'March',
      dayNumber: 9,
      yearNumber: 1990,
    );
    for (final (label, value) in [
      (strings.profileMonthLabel, 'March'),
      (strings.profileDayLabel, '9'),
      (strings.profileYearLabel, '1990'),
    ]) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(
          label: label,
          value: value,
          isButton: true,
          hasTapAction: true,
        ),
      );
    }
    semantics.dispose();
  }, variant: iPhone);
}
