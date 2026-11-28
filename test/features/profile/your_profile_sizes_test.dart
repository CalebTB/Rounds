// Your profile holds on the smallest and the largest phone, at the default
// and the largest text: nothing is cut short, it scrolls instead of
// clipping, the birthday fields move onto more lines rather than break a
// word, and Continue stays on screen, above the keyboard too.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'profile_screen_support.dart';

/// No word inside [field] is broken across lines: each line of text is at
/// least as wide as its longest word.
void expectNoBrokenWords(WidgetTester tester, Finder field) {
  final lines = tester.renderObjectList<RenderParagraph>(
    find.descendant(of: field, matching: find.byType(RichText)),
  );
  for (final paragraph in lines) {
    final text = paragraph.text.toPlainText();
    if (text.isEmpty) continue;
    expect(
      paragraph.size.width,
      greaterThanOrEqualTo(
        paragraph.getMinIntrinsicWidth(double.infinity) - 0.01,
      ),
      reason: '"$text" breaks inside a word',
    );
  }
}

/// About the height of the phone's keyboard, in points.
const double keyboardHeight = 300;

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in [1.0, 2.0]) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('nothing is cut short and Continue stays on screen $where', (
        tester,
      ) async {
        await pumpYourProfile(tester, phone: phone, textScale: scale);
        expect(tester.takeException(), isNull);
        for (final part in [
          find.text(strings.profileTitle),
          find.text(strings.profileNote),
          nameField,
          find.text(strings.profileBirthdayHeading.toUpperCase()),
          monthField,
          dayField,
          yearField,
          find.text(strings.profileYearNote),
        ]) {
          await expectReachable(tester, part);
        }
        for (final field in [nameField, monthField, dayField, yearField]) {
          expectNoBrokenWords(tester, field);
        }
        await expectReachable(tester, continueButton, whole: true);
      });

      testWidgets('long content: the longest month, a full name and every '
          'error line $where', (tester) async {
        await pumpYourProfile(tester, phone: phone, textScale: scale);
        await pressContinue(tester);
        await expectReachable(
          tester,
          find.text(strings.profileFirstNameMissing),
        );
        await expectReachable(tester, find.text(strings.profileMonthMissing));

        await type(tester, nameField, 'Bartholomew-Maximilian Featherstonehau');
        await pickMonth(tester, 'September');
        await type(tester, dayField, '31');
        await leaveField(tester);
        expect(tester.takeException(), isNull);
        final error = find.text(strings.profileDayNotInMonth('September', 30));
        await expectReachable(tester, error);
        for (final field in [nameField, monthField, dayField, yearField]) {
          await expectReachable(tester, field);
          expectNoBrokenWords(tester, field);
        }
        await expectReachable(tester, continueButton, whole: true);
      });

      testWidgets('with the keyboard up, Continue sits above it and the '
          'field being typed in shows $where', (tester) async {
        await pumpYourProfile(tester, phone: phone, textScale: scale);
        await tester.showKeyboard(editableIn(yearField));
        tester.view
          ..viewInsets = const FakeViewPadding(bottom: keyboardHeight)
          ..padding = FakeViewPadding(top: phone.safeArea.top);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final keyboardTop = phone.size.height - keyboardHeight;
        final button = tester.getRect(continueButton);
        expect(button.bottom, lessThanOrEqualTo(keyboardTop));
        expect(continueButton.hitTestable(), findsOneWidget);
        final year = tester.getRect(editableIn(yearField));
        expect(year.top, greaterThanOrEqualTo(phone.safeArea.top));
        expect(year.bottom, lessThanOrEqualTo(button.top));
      });
    }
  }

  testWidgets('a failed Continue with the keyboard up scrolls the birthday\'s '
      'whole line into view, measured once the new line is laid out', (
    tester,
  ) async {
    // Here "Use a day from 1 to 31." gives way to the taller "Pick the
    // month of your birthday.", which would end up behind Continue if the
    // scroll measured the old line.
    const phone = largestPhone;
    await pumpYourProfile(tester, phone: phone, textScale: 2);
    await type(tester, nameField, 'Caleb');
    await type(tester, dayField, '45');
    await leaveField(tester);
    await tester.showKeyboard(editableIn(dayField));
    tester.view
      ..viewInsets = const FakeViewPadding(bottom: keyboardHeight)
      ..padding = FakeViewPadding(top: phone.safeArea.top);
    await tester.pumpAndSettle();

    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    final line = tester.getRect(find.text(strings.profileMonthMissing));
    final button = tester.getRect(continueButton);
    expect(line.bottom, lessThanOrEqualTo(button.top));
    expect(line.top, greaterThanOrEqualTo(phone.safeArea.top));
  });

  testWidgets('on the smallest phone the month takes a line of its own, and '
      'Day and Year share the next', (tester) async {
    await pumpYourProfile(tester, phone: smallestPhone);
    final month = tester.getRect(monthField);
    final day = tester.getRect(dayField);
    final year = tester.getRect(yearField);
    expect(day.top, greaterThan(month.bottom));
    expect(year.top, day.top);
    expect(day.left, month.left);
    expect(year.right, moreOrLessEquals(month.right));
  });

  testWidgets('on the largest phone at the default text they sit side by '
      'side, as the board draws them', (tester) async {
    await pumpYourProfile(tester, phone: largestPhone);
    final month = tester.getRect(monthField);
    expect(tester.getRect(dayField).top, month.top);
    expect(tester.getRect(yearField).top, month.top);
  });
}
