import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/photos/photo_providers.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/birthday_providers.dart';
import 'package:rounds/features/birthday/card/birthday_card_opener.dart';
import 'package:rounds/features/birthday/day/birthday_day_providers.dart';
import 'package:rounds/features/birthday/day/birthday_envelope_watch.dart';
import 'package:rounds/features/birthday/day/birthday_envelopes.dart';
import 'package:rounds/features/birthday/day/envelope_memory.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../../support/fake_birthday_repository.dart';

/// Part D's opener as a fake: each open is kept, and waits on [hold]
/// until the test lets it close.
class FakeCardOpener extends BirthdayCardOpener {
  FakeCardOpener();

  final opens =
      <
        ({String planId, bool fromWindow, ({int at, int of})? place, bool rise})
      >[];

  /// When set, each open waits for it.
  Completer<void>? hold;

  @override
  Future<void> open(
    BuildContext context,
    String planId, {
    bool fromWindow = false,
    ({int at, int of})? place,
    bool rise = true,
  }) async {
    opens.add((
      planId: planId,
      fromWindow: fromWindow,
      place: place,
      rise: rise,
    ));
    await hold?.future;
  }
}

/// A [Listenable] a test can ring.
class Ringer extends ChangeNotifier {
  void ring() => notifyListeners();
}

/// Priya's card from a second group, sent today (Decided 11).
final climbingCard = BirthdayCard(
  planId: 'b1a0c0de-0000-4000-8000-00000000b0b2',
  groupId: 'b1a0c0de-0000-4000-8000-00000000b0a2',
  groupName: 'Climbing crew',
  birthday: priyaBirthday,
  notes: priyaCardNotes.take(4).toList(),
);

/// [child] in a list on the light or dark theme, [width] wide, signed in
/// as Priya with [birthdays] behind the repository, [opener] for Part D's,
/// and a watch that never brings an envelope up by itself.
Future<void> pumpDay(
  WidgetTester tester,
  Widget child, {
  FakeBirthdayRepository? birthdays,
  FakeCardOpener? opener,
  Brightness brightness = Brightness.light,
  double width = 390,
  double textScale = 1,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 844);
  addTearDown(tester.view.reset);
  final repository =
      birthdays ?? FakeBirthdayRepository(caller: () => BdayPeople.priya);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        birthdayRepositoryProvider.overrideWithValue(repository),
        birthdayCardOpenerProvider.overrideWithValue(
          opener ?? FakeCardOpener(),
        ),
        envelopeMemoryProvider.overrideWithValue(MemoryEnvelopeMemory()),
        birthdayEnvelopeWatchProvider.overrideWith((ref) {
          final watch = BirthdayEnvelopeWatch(
            envelopes: BirthdayEnvelopes(
              personId: BdayPeople.priya,
              repository: repository,
              memory: MemoryEnvelopeMemory(),
              opener: FakeCardOpener(),
            ),
            routes: Ringer(),
            broughtBack: Ringer(),
            homeBare: () => false,
            over: () => null,
          );
          ref.onDispose(watch.dispose);
          return watch;
        }),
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
