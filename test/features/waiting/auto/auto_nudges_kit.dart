// The Automatic nudges row on its own, for its tests: on the light theme
// with the strings file, on a 390 by 844 phone, its choices in a
// FakeAutoNudgesRepository, as the app holds it above the sheet's route.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/waiting/auto/auto_nudges_providers.dart';
import 'package:rounds/features/waiting/auto/auto_nudges_row.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../../support/fake_auto_nudges_repository.dart';

const eventId = 'friendsgiving';

/// Pumps the row for Friendsgiving on [repository], at [textScale] times
/// the text size, on a phone [width] points wide.
Future<void> pumpAutoRow(
  WidgetTester tester,
  FakeAutoNudgesRepository repository, {
  double textScale = 1,
  double width = 390,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 844);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [autoNudgesRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        theme: AppTheme.light,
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
          body: ToastHost(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.space4),
              children: const [
                AutoNudgesRow(eventId: eventId, eventTitle: 'Friendsgiving'),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
