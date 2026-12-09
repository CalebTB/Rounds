// Your profile (MvpProfile) as a brand-new test person sees it, through the
// real router on fake repositories: the board, Continue's save, and the
// form's checks (Sprint 1, decisions 5, 6, 7 and 10).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/config/name_limits.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/toast/toast_view.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back_arrow.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/pay_links/pay_links_screen.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:rounds/features/profile/profile_repository.dart';
import 'package:rounds/features/profile/your_profile_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_limits_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/real_font.dart';
import 'profile_screen_support.dart';

const AppColors colors = AppColors.light;

void main() {
  setUpAll(loadRoboto);

  group('the board', () {
    testWidgets('opens on the empty form, step 1 of 2, with no back arrow '
        'and no tab bar', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpYourProfile(tester);

      expect(find.byType(YourProfileScreen), findsOneWidget);
      expect(find.text(strings.profileTitle), findsOneWidget);
      expect(find.text(strings.profileNote), findsOneWidget);
      expect(find.text(strings.profileBirthdayHeading.toUpperCase()), findsOne);
      expect(find.text(strings.profileYearNote), findsOneWidget);
      expect(find.text(strings.profileContinue), findsWidgets);
      for (final label in [
        strings.profileFirstNameLabel,
        strings.profileMonthLabel,
        strings.profileDayLabel,
        strings.profileYearLabel,
      ]) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      expect(
        find.bySemanticsLabel(strings.stepDotsLabel(1, 3)),
        findsOneWidget,
      );
      expect(find.byType(TopBarBackArrow), findsNothing);
      expect(find.byType(AppTabBar), findsNothing);
      semantics.dispose();
    });

    testWidgets('has no Birthday reminders switch (decision 6) and no photo '
        '(Not yet)', (tester) async {
      await pumpYourProfile(tester);
      expect(find.byType(AppSwitch), findsNothing);
      final avatar = tester.widget<AppAvatar>(find.byType(AppAvatar));
      expect(avatar.size, AvatarSize.lg);
      expect(avatar.color, AvatarColor.plum);
      expect(avatar.onTap, isNull);
      expect(avatar.photo, isNull);

      // Tapping it does nothing.
      await tester.tap(find.byType(AppAvatar));
      await tester.pumpAndSettle();
      expect(find.byType(YourProfileScreen), findsOneWidget);
      expect(find.byType(PopupMenuItem<int>), findsNothing);
      expect(
        FocusManager.instance.primaryFocus?.context?.widget,
        isNot(isA<EditableText>()),
      );
    });

    testWidgets('the avatar shows the typed name\'s initial', (tester) async {
      await pumpYourProfile(tester);
      expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).name, isEmpty);
      await type(tester, nameField, 'caleb');
      expect(
        find.descendant(of: find.byType(AppAvatar), matching: find.text('C')),
        findsOneWidget,
      );
    });

    testWidgets('Month, Day and Year sit side by side on an everyday phone, '
        'the board\'s 2 : 1 : 1.4', (tester) async {
      await pumpYourProfile(tester);
      final month = tester.getRect(monthField);
      final day = tester.getRect(dayField);
      final year = tester.getRect(yearField);
      expect(day.top, month.top);
      expect(year.top, month.top);
      expect(day.left - month.right, moreOrLessEquals(AppSpacing.space2));
      expect(year.left - day.right, moreOrLessEquals(AppSpacing.space2));
      expect(month.width / day.width, moreOrLessEquals(2));
      expect(year.width / day.width, moreOrLessEquals(1.4));
    });

    testWidgets('the field box is centred on the avatar', (tester) async {
      await pumpYourProfile(tester);
      final avatar = tester.getRect(find.byType(AppAvatar));
      final box = tester.getRect(
        find.descendant(
          of: nameField,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Container && widget.foregroundDecoration != null,
          ),
        ),
      );
      expect(box.center.dy, moreOrLessEquals(avatar.center.dy));
    });
  });

  group('Continue', () {
    testWidgets('saves the trimmed name, month and day, then pushes Pay links '
        'over Your profile', (tester) async {
      final profiles = await pumpYourProfile(tester);
      await type(tester, nameField, '  Caleb  ');
      await pickMonth(tester, 'March');
      await type(tester, dayField, '9');
      await pressContinue(tester);

      expect(profiles.saved, hasLength(1));
      expect(profiles.saved.single.personId, taylor.id);
      expect(
        profiles.saved.single.profile,
        ProfileDraft(firstName: 'Caleb', birthMonth: 3, birthDay: 9),
      );
      expect(profiles.saved.single.profile.firstName, 'Caleb');
      expect(find.byType(PayLinksScreen), findsOneWidget);
      expect(
        find.byType(YourProfileScreen, skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('saves the year when one is typed', (tester) async {
      final profiles = await pumpYourProfile(tester);
      await fillIn(tester);
      await type(tester, yearField, '1990');
      await pressContinue(tester);
      expect(profiles.saved.single.profile.birthYear, 1990);
    });

    testWidgets('while it saves it shows Saving, ignores taps, and the '
        'keyboard goes down', (tester) async {
      final profiles = await pumpYourProfile(tester);
      await fillIn(tester);
      await type(tester, dayField, '9');
      profiles.hold = Completer<void>();
      expect(hasFocus(tester, dayField), isTrue);

      await pressContinue(tester, settle: false);
      await tester.pump();
      final button = tester.widget<AppButton>(continueButton);
      expect(button.loading, isTrue);
      expect(button.loadingLabel, strings.profileSaving);
      expect(find.text(strings.profileSaving), findsOneWidget);
      expect(hasFocus(tester, dayField), isFalse);

      await tester.tap(continueButton);
      await tester.tap(nameField, warnIfMissed: false);
      await tester.pump();
      expect(hasFocus(tester, nameField), isFalse);

      profiles.hold!.complete();
      await tester.pumpAndSettle();
      expect(profiles.saved, hasLength(1));
      expect(find.byType(PayLinksScreen), findsOneWidget);
    });

    testWidgets('a failed save says so in a toast, keeps everything typed, '
        'and Retry saves again', (tester) async {
      final profiles = FakeProfileRepository()
        ..saveFailure = const ProfileSaveFailure(
          ProfileSaveProblem.unreachable,
        );
      await pumpYourProfile(tester, profiles: profiles);
      await fillIn(tester);
      await type(tester, yearField, '1990');
      await pressContinue(tester);

      expect(find.text(strings.profileSaveFailed), findsOneWidget);
      expect(find.byType(YourProfileScreen), findsOneWidget);
      expect(textIn(tester, nameField), 'Caleb');
      expect(find.text('March'), findsOneWidget);
      expect(textIn(tester, dayField), '9');
      expect(textIn(tester, yearField), '1990');
      expect(tester.widget<AppButton>(continueButton).loading, isFalse);

      // The toast floats above Continue, not over it.
      final toast = tester.getRect(find.byType(AppToastView));
      expect(toast.bottom, lessThan(tester.getRect(continueButton).top));

      profiles.saveFailure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(profiles.saved, hasLength(2));
      expect(find.byType(PayLinksScreen), findsOneWidget);
    });

    testWidgets('a save that never answers gives up after '
        'LoadingTiming.giveUpAfter and says so', (tester) async {
      final profiles = await pumpYourProfile(tester);
      await fillIn(tester);
      profiles.hold = Completer<void>();
      await pressContinue(tester, settle: false);
      await tester.pump(LoadingTiming.giveUpAfter);
      await tester.pumpAndSettle();
      expect(find.text(strings.profileSaveFailed), findsOneWidget);
      expect(tester.widget<AppButton>(continueButton).loading, isFalse);
      profiles.hold!.complete();
    });

    testWidgets('the server refusing the name says so under the name, and '
        'a change clears it', (tester) async {
      final profiles = FakeProfileRepository()
        ..saveFailure = const ProfileSaveFailure(ProfileSaveProblem.refused);
      await pumpYourProfile(tester, profiles: profiles);
      await fillIn(tester);
      await pressContinue(tester);
      expect(find.text(strings.profileFirstNameRefused), findsOneWidget);
      expect(find.text(strings.profileSaveFailed), findsNothing);
      expect(ringOf(tester, nameField), colors.danger);

      await type(tester, nameField, 'Cal');
      await tester.pumpAndSettle();
      expect(find.text(strings.profileFirstNameRefused), findsNothing);
    });

    testWidgets('a refused name stays refused through tapping in and out, '
        'and Continue doesn\'t send it again', (tester) async {
      final profiles = FakeProfileRepository()
        ..saveFailure = const ProfileSaveFailure(ProfileSaveProblem.refused);
      await pumpYourProfile(tester, profiles: profiles);
      await fillIn(tester);
      await pressContinue(tester);
      expect(find.text(strings.profileFirstNameRefused), findsOneWidget);

      await tester.tap(editableIn(nameField));
      await tester.pump();
      await leaveField(tester);
      expect(find.text(strings.profileFirstNameRefused), findsOneWidget);
      expect(ringOf(tester, nameField), colors.danger);

      profiles.saveFailure = null;
      await pressContinue(tester);
      expect(profiles.saved, hasLength(1), reason: 'only the refused try');
      expect(find.text(strings.profileFirstNameRefused), findsOneWidget);
      expect(find.byType(YourProfileScreen), findsOneWidget);
    });

    testWidgets('with nothing filled in, it saves nothing and says what is '
        'missing', (tester) async {
      final profiles = await pumpYourProfile(tester);
      await pressContinue(tester);
      expect(profiles.saved, isEmpty);
      expect(find.text(strings.profileFirstNameMissing), findsOneWidget);
      // The birthday has one line: its first problem.
      expect(find.text(strings.profileMonthMissing), findsOneWidget);
      expect(find.text(strings.profileYearNote), findsNothing);
      expect(ringOf(tester, nameField), colors.danger);
      expect(ringOf(tester, monthField), colors.danger);
      expect(ringOf(tester, dayField), colors.danger);
      expect(ringOf(tester, yearField), colors.fill, reason: 'optional');

      // Picking the month clears its line; the day's shows next.
      await pickMonth(tester, 'March');
      expect(find.text(strings.profileMonthMissing), findsNothing);
      expect(find.text(strings.profileDayMissing), findsOneWidget);
      expect(ringOf(tester, monthField), colors.fill);

      // Typing a day clears it, and the year's note comes back.
      await type(tester, dayField, '9');
      await tester.pumpAndSettle();
      expect(find.text(strings.profileDayMissing), findsNothing);
      expect(find.text(strings.profileYearNote), findsOneWidget);
      expect(ringOf(tester, dayField), colors.plum, reason: 'still typing');
    });
  });

  group('checks', () {
    testWidgets('nothing is checked on each key; leaving the field checks '
        'it, and fixing it clears the error at once', (tester) async {
      await pumpYourProfile(tester);
      await type(tester, dayField, '45');
      await tester.pumpAndSettle();
      expect(find.text(strings.profileDayNotValid(31)), findsNothing);

      await leaveField(tester);
      expect(find.text(strings.profileDayNotValid(31)), findsOneWidget);
      expect(ringOf(tester, dayField), colors.danger);

      await type(tester, dayField, '4');
      await tester.pumpAndSettle();
      expect(find.text(strings.profileDayNotValid(31)), findsNothing);
      expect(ringOf(tester, dayField), isNot(colors.danger));
    });

    testWidgets('an empty field passed through isn\'t flagged until '
        'Continue', (tester) async {
      await pumpYourProfile(tester);
      await tester.tap(editableIn(nameField));
      await tester.pump();
      await tester.tap(editableIn(dayField));
      await tester.pump();
      await leaveField(tester);
      expect(find.text(strings.profileFirstNameMissing), findsNothing);
      expect(find.text(strings.profileDayMissing), findsNothing);
    });

    testWidgets('a day past the month\'s end names the month', (tester) async {
      await pumpYourProfile(tester);
      await pickMonth(tester, 'April');
      await type(tester, dayField, '31');
      await leaveField(tester);
      expect(find.text(strings.profileDayNotInMonth('April', 30)), findsOne);

      // Another month with 31 days clears it.
      await pickMonth(tester, 'May');
      expect(
        find.text(strings.profileDayNotInMonth('April', 30)),
        findsNothing,
      );
      expect(find.text(strings.profileYearNote), findsOneWidget);
    });

    testWidgets('February 29 is fine with no year, and wrong with a year '
        'that isn\'t a leap year', (tester) async {
      final profiles = await pumpYourProfile(tester);
      await type(tester, nameField, 'Caleb');
      await pickMonth(tester, 'February');
      await type(tester, dayField, '29');
      await leaveField(tester);
      expect(find.text(strings.profileYearNote), findsOneWidget);

      await type(tester, yearField, '2001');
      await leaveField(tester);
      expect(find.text(strings.profileDayNotInYear(2001)), findsOneWidget);
      expect(ringOf(tester, dayField), colors.danger);
      expect(ringOf(tester, yearField), colors.danger);

      await type(tester, yearField, '2000');
      await tester.pumpAndSettle();
      expect(find.text(strings.profileDayNotInYear(2001)), findsNothing);
      await pressContinue(tester);
      expect(profiles.saved.single.profile.birthYear, 2000);
    });

    testWidgets('a year that can\'t be a birth year: from 1900 to this year '
        'on the clock', (tester) async {
      await pumpYourProfile(tester);
      final message = strings.profileYearNotPlausible(1900, testToday.year);
      await type(tester, yearField, '1899');
      await leaveField(tester);
      expect(find.text(message), findsOneWidget);
      await type(tester, yearField, '${testToday.year}');
      await tester.pumpAndSettle();
      expect(find.text(message), findsNothing);
      await type(tester, yearField, '${testToday.year + 1}');
      await leaveField(tester);
      expect(find.text(message), findsOneWidget);
    });

    testWidgets('Day and Year take digits only, two and four of them', (
      tester,
    ) async {
      await pumpYourProfile(tester);
      await type(tester, dayField, '1a23');
      expect(textIn(tester, dayField), '12');
      await type(tester, yearField, '19-905');
      expect(textIn(tester, yearField), '1990');
    });

    testWidgets('the first name stops at app_config\'s limit', (tester) async {
      await pumpYourProfile(
        tester,
        limits: FakeLimitsRepository(
          limits: const NameLimits(firstName: 5, groupName: 40, circleName: 40),
        ),
      );
      await type(tester, nameField, 'Christopher');
      expect(textIn(tester, nameField), 'Chris');
    });

    testWidgets('a name typed before the limit arrived, and too long, says '
        'so', (tester) async {
      final limits = FakeLimitsRepository(
        limits: const NameLimits(firstName: 5, groupName: 40, circleName: 40),
      )..hold = Completer<void>();
      await pumpYourProfile(tester, limits: limits);
      await type(tester, nameField, 'Christopher');
      expect(textIn(tester, nameField), 'Christopher');
      limits.hold!.complete();
      await tester.pumpAndSettle();
      await leaveField(tester);
      expect(find.text(strings.profileFirstNameTooLong(5)), findsOneWidget);
    });

    testWidgets('limits that couldn\'t be read leave the field without a '
        'maximum; the screen still saves', (tester) async {
      final limits = FakeLimitsRepository()..error = Exception('offline');
      final profiles = await pumpYourProfile(tester, limits: limits);
      expect(find.byType(ErrorState), findsNothing);
      await fillIn(tester);
      await pressContinue(tester);
      expect(profiles.saved, hasLength(1));
    });
  });
}
