// Your profile holds on the smallest and the largest phone, at the default
// and the largest text: nothing is cut short, it scrolls instead of
// clipping, the birthday fields move onto more lines rather than break a
// word, and Continue stays on screen, above the keyboard too.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/profile/profile_repository.dart';

import '../../support/app_harness.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import 'profile_screen_support.dart';

/// About the height of the phone's keyboard, in points.
const double keyboardHeight = 300;

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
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
          expectNoBrokenWords(tester, within: field);
        }
        expectNoBrokenWords(tester);
        await expectReachable(tester, continueButton, whole: true);
      });

      testWidgets('long content: the longest month, a full name and every '
          'error line $where', (tester) async {
        final profiles = await pumpYourProfile(
          tester,
          phone: phone,
          textScale: scale,
        );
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
          expectNoBrokenWords(tester, within: field);
        }
        expectNoBrokenWords(tester);
        await expectReachable(tester, continueButton, whole: true);

        // The longest line under the name: the server refusing it. On the
        // smallest phone at about 3.1x its widest word, "numbers", is
        // wider than the room beside the avatar, which goes over the field.
        await type(tester, dayField, '30');
        await leaveField(tester);
        profiles.saveFailure = const ProfileSaveFailure(
          ProfileSaveProblem.refused,
        );
        await pressContinue(tester);
        final refused = find.text(strings.profileFirstNameRefused);
        await expectReachable(tester, refused);
        expectNoBrokenWords(tester, within: nameField);
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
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
        expectNoBrokenWords(tester);
      });
    }
  }

  /// Where the avatar is against the name field: beside it, its box
  /// centred on the avatar, as MvpProfile draws it, or over it, `space-4`
  /// above its box, at its start.
  ({bool beside, bool over}) avatarAgainstField(WidgetTester tester) {
    final avatar = tester.getRect(find.byType(AppAvatar));
    final field = tester.getRect(nameField);
    final fieldDrop = (AppSizes.avatarLg - AppSizes.fieldMin) / 2;
    return (
      beside:
          field.left == avatar.right + AppSpacing.space4 &&
          field.top == avatar.top + fieldDrop,
      over:
          field.left == avatar.left &&
          field.top == avatar.bottom + AppSpacing.space4,
    );
  }

  /// Fills in a birthday and sends a name the server refuses.
  Future<void> refuseTheName(
    WidgetTester tester,
    FakeProfileRepository profiles,
  ) async {
    await pickMonth(tester, 'September');
    await type(tester, dayField, '30');
    await leaveField(tester);
    profiles.saveFailure = const ProfileSaveFailure(ProfileSaveProblem.refused);
    await pressContinue(tester);
    expect(find.text(strings.profileFirstNameRefused), findsOneWidget);
  }

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    testWidgets('at the default text the avatar stays beside the name field '
        'with a long name typed and with the refused name\'s line, on the '
        '${phone.name}', (tester) async {
      final profiles = await pumpYourProfile(tester, phone: phone);
      expect(avatarAgainstField(tester).beside, isTrue, reason: 'empty');
      // A long name scrolls in its one line; only a word of it too wide
      // for the room beside the avatar would move it.
      await type(tester, nameField, 'Bartholomew-Maximilian Featherstonehau');
      await tester.pumpAndSettle();
      expect(avatarAgainstField(tester).beside, isTrue, reason: 'typed');
      await refuseTheName(tester, profiles);
      expect(avatarAgainstField(tester).beside, isTrue, reason: 'refused');
      expectNoBrokenWords(tester);
    });
  }

  // The name typed scrolls sideways in its one line, so no word of it is
  // ever broken and it doesn't count where the avatar goes: typing never
  // moves the field. "Christopher" once sent the avatar over the field on
  // its eleventh letter at 2x on the smallest phone, and back on a delete.
  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      for (final bold in [false, true]) {
        testWidgets('typing a name letter by letter never moves the name '
            'field against the avatar, on the ${phone.name} at ${scale}x '
            'text${bold ? ', with Bold Text' : ''}', (tester) async {
          if (bold) {
            tester.platformDispatcher.accessibilityFeaturesTestValue =
                const FakeAccessibilityFeatures(boldText: true);
            addTearDown(
              tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
            );
          }
          await pumpYourProfile(tester, phone: phone, textScale: scale);
          Offset fieldFromAvatar() =>
              tester.getTopLeft(nameField) -
              tester.getTopLeft(find.byType(AppAvatar));
          await tester.tap(nameField);
          await tester.pumpAndSettle();
          final from = fieldFromAvatar();
          final width = tester.getSize(nameField).width;
          for (final name in [
            'Christopher',
            'Bartholomew-Maximilian Featherstonehau',
          ]) {
            for (var letters = 1; letters <= name.length; letters++) {
              final typed = name.substring(0, letters);
              await type(tester, nameField, typed);
              expect(fieldFromAvatar(), from, reason: typed);
              expect(tester.getSize(nameField).width, width, reason: typed);
            }
          }
          expectNoBrokenWords(tester, within: nameField);
        });
      }
    }
  }

  testWidgets('on the smallest phone at about 3.1x the refused name\'s line '
      'puts the avatar over the field, so "numbers" isn\'t broken', (
    tester,
  ) async {
    final profiles = await pumpYourProfile(
      tester,
      phone: smallestPhone,
      textScale: largestTextScale,
    );
    await type(tester, nameField, 'Caleb');
    await tester.pumpAndSettle();
    expect(avatarAgainstField(tester).beside, isTrue, reason: 'typed');
    await refuseTheName(tester, profiles);
    expect(avatarAgainstField(tester).over, isTrue, reason: 'refused');
    expectNoBrokenWords(tester, within: nameField);
  });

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
    expectNoBrokenWords(tester);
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
    expectNoBrokenWords(tester);
  });

  testWidgets('on the largest phone at the default text they sit side by '
      'side, as the board draws them', (tester) async {
    await pumpYourProfile(tester, phone: largestPhone);
    final month = tester.getRect(monthField);
    expect(tester.getRect(dayField).top, month.top);
    expect(tester.getRect(yearField).top, month.top);
    expectNoBrokenWords(tester);
  });
}
