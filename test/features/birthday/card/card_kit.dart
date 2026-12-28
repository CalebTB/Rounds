// bday-1, Part D: the card on fakes, opened over a plain screen as Home's
// card or the envelope's show opens it, with Priya signed in.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/photos/photo_providers.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/birthday/birthday_providers.dart';
import 'package:rounds/features/you/you_profile.dart';
import 'package:rounds/features/you/you_providers.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../../support/app_harness.dart' show Phone, everydayPhone;
import '../../../support/fake_birthday_repository.dart';

/// Priya's own profile, as the greeting reads it.
const priyaProfile = YouProfile(
  firstName: 'Priya',
  birthMonth: 12,
  birthDay: 15,
);

/// A plain screen standing for Home, to open the card over.
class UnderCard extends StatelessWidget {
  const UnderCard({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.expand());
}

/// [birthdays] behind the app on [phone] at [textScale], Priya signed in
/// with [profile] (null: her profile can't be read), on [UnderCard], in
/// the look of [theme] (the app's own unless a group's is given).
Future<void> pumpUnderCard(
  WidgetTester tester, {
  required FakeBirthdayRepository birthdays,
  YouProfile? profile = priyaProfile,
  Brightness brightness = Brightness.light,
  GroupTheme theme = GroupTheme.original,
  Phone phone = everydayPhone,
  double textScale = 1,
  bool reduceMotion = false,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = phone.size
    ..padding = phone.safeArea
    ..viewPadding = phone.safeArea;
  addTearDown(tester.view.reset);
  if (reduceMotion) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        birthdayRepositoryProvider.overrideWithValue(birthdays),
        currentPersonProvider.overrideWithValue(null),
        profilePhotoPathsProvider.overrideWith((ref) async => const {}),
        youProfileProvider.overrideWith((ref) async {
          final mine = profile;
          if (mine == null) throw StateError('unreadable');
          return mine;
        }),
      ],
      child: MaterialApp(
        theme: AppTheme.of(theme, brightness),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeListResolutionCallback: (phone, _) => appLocaleFor(phone),
        builder: (context, page) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: page!,
        ),
        home: const UnderCard(),
      ),
    ),
  );
  await tester.pump();
}

/// Where to open the card from.
BuildContext underCard(WidgetTester tester) =>
    tester.element(find.byType(UnderCard));

/// The English strings.
AppLocalizations get words => lookupAppLocalizations(const Locale('en'));

/// Whether a semantics node labelled [label] is a dialog's route name.
bool namesRoute(WidgetTester tester, String label) => tester
    .getSemantics(find.bySemanticsLabel(label).first)
    .flagsCollection
    .namesRoute;
