import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/photos/photo_providers.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/birthday/birthday_providers.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../support/fake_birthday_repository.dart';

/// [child] on the light or dark theme, [width] wide, in a list with
/// `space-4` round it, with [birthdays] behind `birthdayRepositoryProvider`
/// and no one's photo, so every face shows its initial.
Future<void> pumpBirthday(
  WidgetTester tester,
  Widget child, {
  FakeBirthdayRepository? birthdays,
  Brightness brightness = Brightness.light,
  double width = 390,
  double textScale = 1,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        birthdayRepositoryProvider.overrideWithValue(
          birthdays ?? FakeBirthdayRepository(),
        ),
        currentPersonProvider.overrideWithValue(null),
        profilePhotoPathsProvider.overrideWith((ref) async => const {}),
      ],
      child: MaterialApp(
        theme: brightness == Brightness.light ? AppTheme.light : AppTheme.dark,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeListResolutionCallback: (phone, _) => appLocaleFor(phone),
        builder: (context, page) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: page!,
        ),
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.space4),
            children: [child],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
