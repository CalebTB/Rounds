// Sprint 14, Dark mode: its "Done when" list, line by line. What only a real
// phone can show is in docs/sprints/sprint-14-phone-steps.md.
//
//   1. every screen walked in dark          -> phone only (step 1)
//   2. light <-> dark with Rounds open      -> group 2 (the Control Centre: phone)
//   3. contrast                             -> test/theme/token_contrast_test.dart
//   4. the QR still scans in dark           -> group 4 (a camera: phone)
//   5. nothing asks "is it dark?"           -> group 5; scripts/check_dart.py
//      rejects it on write, and scripts/selftest.py proves that ("a dark check")
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/sign_in_method.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/launch/return_cover.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/crew/invite_qr_card.dart';
import 'package:rounds/features/sign_in/apple_sign_in_button.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../features/sign_in/sign_in_test_world.dart';
import '../support/app_harness.dart';
import '../support/fake_apple_sign_in.dart';
import '../support/fake_auth.dart';

void dark(WidgetTester tester) =>
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;

void light(WidgetTester tester) =>
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;

/// The style the root `AnnotatedRegion` hands the phone's bars.
SystemUiOverlayStyle? rootBars(WidgetTester tester) {
  final regions = find.byType(AnnotatedRegion<SystemUiOverlayStyle>);
  return tester
      .widget<AnnotatedRegion<SystemUiOverlayStyle>>(regions.first)
      .value;
}

/// Apple's button on the theme [mode] picks, in a bare app.
Future<void> pumpAppleButton(WidgetTester tester, ThemeMode mode) async {
  usePhone(tester, everydayPhone);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appleSignInProvider.overrideWithValue(FakeAppleSignIn())],
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: Center(child: AppleSignInButton())),
      ),
    ),
  );
}

SignInWithAppleButtonStyle appleStyle(WidgetTester tester) => tester
    .widget<SignInWithAppleButton>(find.byType(SignInWithAppleButton))
    .style;

void main() {
  group('2. switching the phone between light and dark changes it at once', () {
    testWidgets(
      'colours, bars and the keyboard follow, in one frame, both ways',
      (tester) async {
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        light(tester);
        final world = SignInWorld();
        await world.open(tester);
        await tester.tap(find.text(strings.welcomeContinueWithEmail));
        await tester.pumpAndSettle();

        BuildContext screen() => tester.element(find.byType(Scaffold).last);
        EditableText field() =>
            tester.widget<EditableText>(find.byType(EditableText).first);

        expect(screen().colors, AppColors.light);
        expect(rootBars(tester), SystemBars.onLight);
        expect(field().keyboardAppearance, Brightness.light);

        dark(tester);
        await tester.pump(); // one frame, no settling
        expect(screen().colors, AppColors.dark);
        expect(Theme.of(screen()).scaffoldBackgroundColor, AppColors.dark.bg);
        expect(rootBars(tester), SystemBars.onDark);
        expect(field().keyboardAppearance, Brightness.dark);

        light(tester);
        await tester.pump();
        expect(screen().colors, AppColors.light);
        expect(Theme.of(screen()).scaffoldBackgroundColor, AppColors.light.bg);
        expect(rootBars(tester), SystemBars.onLight);
        expect(field().keyboardAppearance, Brightness.light);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a signed-in Home follows too, with nothing left behind', (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      light(tester);
      await pumpApp(tester, auth: FakeAuth.signedInAs(testPeople[0]));
      await tester.pumpAndSettle();
      dark(tester);
      await tester.pump();
      for (final e in tester.elementList(find.byType(Scaffold))) {
        expect(Theme.of(e).scaffoldBackgroundColor, AppColors.dark.bg);
        expect(e.colors, AppColors.dark);
      }
      expect(rootBars(tester), SystemBars.onDark);
    });
  });

  group('3. contrast', () {
    test('is test/theme/token_contrast_test.dart', () {
      expect(File('test/theme/token_contrast_test.dart').existsSync(), isTrue);
    });
  });

  group('4. the QR still scans with the phone in dark', () {
    testWidgets('modules stay plum on the light surface; the hint goes dark', (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      dark(tester);
      usePhone(tester, everydayPhone);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.system,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: InviteQrCard(code: 'K7Q2XM', groupName: 'The Usuals'),
          ),
        ),
      );
      await tester.pump();

      final qr = tester.widget<QrImageView>(find.byType(QrImageView));
      expect(qr.eyeStyle.color, AppColors.light.plum);
      expect(qr.dataModuleStyle.color, AppColors.light.plum);
      expect(qr.backgroundColor, AppColors.light.surface);
      final tile = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.byType(QrImageView),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((tile.decoration as BoxDecoration).color, AppColors.light.surface);

      final hint = tester.widget<Text>(find.text(strings.crewInviteLinkQrHint));
      expect(hint.style!.color, AppColors.dark.textMuted);
    });
  });

  group('5. no widget asks whether the theme is dark', () {
    test('no file under lib/ checks for dark mode', () {
      final ask = RegExp(
        r'\bBrightness\.dark\b|\.brightness\s*==|\bisDark\w*\b',
      );
      // The theme's own files and the system bars name the two looks.
      const allowed = ['lib/core/theme/', 'lib/l10n/generated/'];
      final hits = <String>[];
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        if (allowed.any(f.path.startsWith)) continue;
        if (ask.hasMatch(f.readAsStringSync())) hits.add(f.path);
      }
      expect(hits, isEmpty);
    });
  });

  group('Welcome, the launch cover and Apple stay as the boards draw them', () {
    testWidgets('Welcome in dark is on light plum, with a white Apple button', (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      dark(tester);
      await SignInWorld().open(
        tester,
        methods: [SignInMethod.email, SignInMethod.apple],
      );
      await tester.pumpAndSettle();

      final welcome = find.byType(WelcomeScreen);
      final scaffold = tester.widget<Scaffold>(
        find.descendant(of: welcome, matching: find.byType(Scaffold)).first,
      );
      expect(scaffold.backgroundColor, AppColors.light.plum);
      expect(appleStyle(tester), SignInWithAppleButtonStyle.white);
    });

    testWidgets('the launch cover is on light plum in dark', (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      dark(tester);
      await pumpApp(
        tester,
        auth: FakeAuth.signedInAs(testPeople[0]),
        settle: false,
      );
      await tester.pump();
      final cover = tester.element(find.byType(ReturnCover));
      expect(cover.colors, AppColors.light);
      expect(cover.colors.plum, AppColors.light.plum);
      // Let the cover finish so no timer is left.
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('Apple\'s button is black in light', (tester) async {
      await pumpAppleButton(tester, ThemeMode.light);
      expect(appleStyle(tester), SignInWithAppleButtonStyle.black);
    });

    testWidgets('Apple\'s button is white in dark', (tester) async {
      await pumpAppleButton(tester, ThemeMode.dark);
      expect(appleStyle(tester), SignInWithAppleButtonStyle.white);
    });
  });
}
