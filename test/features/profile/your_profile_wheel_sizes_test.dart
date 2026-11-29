// Your profile on iPhone holds on the smallest, the everyday and the
// largest phone at 1x, 2x and about 3.1x text, with Bold Text off and on
// (decision 28), with the birthday on the date wheel (decision 31): the
// three fields grow with the text and move onto more lines rather than
// break a word, the wheel over them stops growing at its cap, Continue
// stays on screen, and the open wheel takes the keyboard's place: the
// fields it fills sit fully above it.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/wheels/wheel_column.dart';
import 'package:rounds/core/widgets/wheels/wheel_popup.dart';
import 'package:rounds/features/profile/profile_repository.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../../support/wheels.dart';
import 'profile_screen_support.dart';

final iPhone = TargetPlatformVariant.only(TargetPlatform.iOS);

void main() {
  setUpAll(loadRobotoAsIphoneFont);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      for (final bold in [false, true]) {
        testWidgets('nothing is cut short and Continue stays on screen, on '
            'iPhone $where${bold ? ', with Bold Text' : ''}', (tester) async {
          if (bold) boldTextOn(tester);
          await pumpYourProfile(tester, phone: phone, textScale: scale);
          expect(tester.takeException(), isNull);
          for (final part in [
            find.text(strings.profileTitle),
            nameField,
            monthPicker,
            dayPicker,
            yearPicker,
            find.text(strings.profileYearNote),
          ]) {
            await expectReachable(tester, part);
          }
          expectNoBrokenWords(tester);
          await expectReachable(tester, continueButton, whole: true);
        }, variant: iPhone);
      }

      for (final (label, tapped) in [
        ('Month', () => monthPicker),
        ('Day', () => dayPicker),
        ('Year', () => yearPicker),
      ]) {
        testWidgets('tapping $label, the open wheel takes the keyboard\'s '
            'place: the birthday sits fully above it, on iPhone $where', (
          tester,
        ) async {
          await pumpYourProfile(tester, phone: phone, textScale: scale);
          await openWheel(tester, tapped());
          expect(tester.takeException(), isNull);
          final wheelTop =
              tester.getRect(find.byType(WheelPopup)).top + phone.safeArea.top;
          // On the smallest phone at about 3.1x the three take a line each,
          // 436 pt in the 504 pt under the top bar: no layout puts them all
          // above a wheel. There the one tapped sits above it.
          final allFit = !(phone == smallestPhone && scale == largestTextScale);
          for (final field in [monthPicker, dayPicker, yearPicker]) {
            if (!allFit && field != tapped()) continue;
            final box = tester.getRect(field);
            expect(
              box.bottom,
              lessThanOrEqualTo(wheelTop - AppSpacing.space4 + 0.5),
              reason: '$field ends at ${box.bottom}, the wheel at $wheelTop',
            );
            expect(box.top, greaterThanOrEqualTo(phone.safeArea.top));
          }
          await tester.tap(find.text(strings.monthPickerDone));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await expectReachable(tester, continueButton, whole: true);
        }, variant: iPhone);
      }

      testWidgets('the date wheel opens over it and holds, and the longest '
          'birthday and every error line fit, on iPhone $where', (
        tester,
      ) async {
        final profiles = await pumpYourProfile(
          tester,
          phone: phone,
          textScale: scale,
        );
        await pressContinue(tester);
        await expectReachable(tester, find.text(strings.profileMonthMissing));

        await openWheel(tester, dayPicker);
        expect(tester.takeException(), isNull);
        final done = find.text(strings.monthPickerDone);
        await expectReachable(tester, done);
        expect(
          tester.getTopLeft(done).dy,
          greaterThanOrEqualTo(phone.safeArea.top),
        );
        await turnTo(tester, strings.wheelMonthLabel, 'September');
        await turnTo(tester, strings.wheelDayLabel, '30');
        await turnTo(tester, strings.wheelYearLabel, '${testToday.year}');
        for (final column in [
          strings.wheelMonthLabel,
          strings.wheelDayLabel,
          strings.wheelYearLabel,
        ]) {
          final rect = tester.getRect(wheelColumn(column));
          expect(rect.left, greaterThanOrEqualTo(0), reason: column);
          expect(rect.right, lessThanOrEqualTo(phone.size.width));
        }
        expect(
          find.descendant(
            of: wheelIn(strings.wheelMonthLabel),
            matching: find.text('September').hitTestable(),
          ),
          findsOneWidget,
        );
        expectNoBrokenWords(tester);
        await tester.tap(done);
        await tester.pumpAndSettle();
        expect(find.byType(WheelColumn), findsNothing);

        await type(tester, nameField, 'Bartholomew-Maximilian Featherstonehau');
        await tester.pumpAndSettle();
        for (final field in [nameField, monthPicker, dayPicker, yearPicker]) {
          await expectReachable(tester, field);
          expectNoBrokenWords(tester, within: field);
        }
        expect(valueIn(tester, monthPicker), 'September');
        expectNoBrokenWords(tester);
        await expectReachable(tester, continueButton, whole: true);

        // The longest line under the name: the server refusing it.
        profiles.saveFailure = const ProfileSaveFailure(
          ProfileSaveProblem.refused,
        );
        await pressContinue(tester);
        await expectReachable(
          tester,
          find.text(strings.profileFirstNameRefused),
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      }, variant: iPhone);
    }
  }
}

void boldTextOn(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(boldText: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}
