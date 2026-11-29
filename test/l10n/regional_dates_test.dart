// Dates follow the phone's region, with English words (decision 22):
// birthdays and "Works until" come out in the order of the phone's English
// locale, "9 Mar" on a UK phone and "Mar 9" on a US one, and a phone in a
// language the app doesn't have falls back to US English.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/crew/invite_screen.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../features/crew/crew_test_kit.dart';
import '../support/app_harness.dart';
import '../support/fake_auth.dart';

/// Puts the test's phone in [locales], in its order of preference, until
/// the test ends.
void usePhoneLocales(WidgetTester tester, List<Locale> locales) {
  tester.platformDispatcher.localesTestValue = locales;
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
}

/// [text] in Sam's own row on Crew.
Finder inSamsRow(String text) =>
    find.descendant(of: rowFor(strings.crewYou), matching: find.text(text));

void main() {
  final sam = testPeople[0];

  group('the locale the app runs in', () {
    test('the phone\'s English locale, region and all', () {
      expect(
        appLocaleFor(const [Locale('en', 'GB')]),
        const Locale('en', 'GB'),
      );
      expect(
        appLocaleFor(const [Locale('en', 'AU')]),
        const Locale('en', 'AU'),
      );
      expect(
        appLocaleFor(const [Locale('en', 'US')]),
        const Locale('en', 'US'),
      );
      expect(appLocaleFor(const [Locale('en')]), const Locale('en'));
    });

    test('a language the app doesn\'t have falls back to US English', () {
      expect(appLocaleFor(const [Locale('fr', 'FR')]), appFallbackLocale);
      expect(appLocaleFor(const [Locale('ja', 'JP')]), appFallbackLocale);
      expect(appLocaleFor(const []), appFallbackLocale);
      expect(appLocaleFor(null), appFallbackLocale);
      expect(appFallbackLocale, const Locale('en', 'US'));
    });

    test('an English locale further down the phone\'s list is used', () {
      expect(
        appLocaleFor(const [Locale('fr', 'FR'), Locale('en', 'CA')]),
        const Locale('en', 'CA'),
      );
    });

    test('the script is dropped, so intl finds the region\'s formats', () {
      expect(
        appLocaleFor(const [
          Locale.fromSubtags(
            languageCode: 'en',
            scriptCode: 'Latn',
            countryCode: 'GB',
          ),
        ]),
        const Locale('en', 'GB'),
      );
    });
  });

  group('the strings format dates in the whole locale', () {
    Future<AppLocalizations> stringsFor(
      WidgetTester tester,
      Locale locale,
    ) async {
      late AppLocalizations loaded;
      await tester.pumpWidget(
        Localizations(
          locale: locale,
          delegates: appLocalizationsDelegates,
          child: Builder(
            builder: (context) {
              loaded = AppLocalizations.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      return loaded;
    }

    testWidgets('UK, Australia and the US', (tester) async {
      final birthday = DateTime(2000, 3, 9);
      final ends = DateTime(2026, 12, 5, 11, 35);

      final uk = await stringsFor(tester, const Locale('en', 'GB'));
      expect(uk.crewBirthday(birthday), 'Birthday 9 Mar');
      expect(uk.inviteWorksUntil(ends), 'Works until Sat 5 Dec.');

      final australia = await stringsFor(tester, const Locale('en', 'AU'));
      expect(australia.crewBirthday(birthday), 'Birthday 9 Mar');

      final us = await stringsFor(tester, const Locale('en', 'US'));
      expect(us.crewBirthday(birthday), 'Birthday Mar 9');
      expect(us.inviteWorksUntil(ends), 'Works until Sat, Dec 5.');

      // The words stay the same everywhere.
      expect(uk.crewYou, us.crewYou);
    });
  });

  group('on the screens', () {
    testWidgets('a UK phone: Crew shows "Birthday 10 Jan" and Invite "Works '
        'until Sat 5 Dec."', (tester) async {
      usePhoneLocales(tester, const [Locale('en', 'GB')]);
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      expect(
        Localizations.localeOf(tester.element(find.byType(Scaffold).first)),
        const Locale('en', 'GB'),
      );
      await openCrew(tester);
      // fakePeople: the first test person is born on January 10.
      expect(inSamsRow('Birthday 10 Jan'), findsOneWidget);

      await openInvite(tester);
      expect(
        find.descendant(
          of: find.byType(InviteScreen),
          matching: find.text('Works until Sat 5 Dec.'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a US phone: "Birthday Jan 10" and "Works until Sat, Dec 5."', (
      tester,
    ) async {
      usePhoneLocales(tester, const [Locale('en', 'US')]);
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openCrew(tester);
      expect(inSamsRow('Birthday Jan 10'), findsOneWidget);
      await openInvite(tester);
      expect(
        find.descendant(
          of: find.byType(InviteScreen),
          matching: find.text('Works until Sat, Dec 5.'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a French phone falls back to US English', (tester) async {
      usePhoneLocales(tester, const [Locale('fr', 'FR')]);
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openCrew(tester);
      expect(
        Localizations.localeOf(tester.element(find.byType(CrewScreen))),
        appFallbackLocale,
      );
      expect(inSamsRow('Birthday Jan 10'), findsOneWidget);
      expect(find.text(strings.tabCrew), findsWidgets);
    });
  });
}
