// Sign the group card (bday-1, Part C) on fakes, as V2BdayCard and
// V2BdayCardSigned draw it: Caleb signing Priya's card in The Usuals, under
// a plan page stand-in in the Crew tab, so Back has somewhere to go.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/signed_in_person.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_provider.dart';
import 'package:rounds/core/clock/time_zone_provider.dart';
import 'package:rounds/core/config/limits_providers.dart';
import 'package:rounds/core/connectivity/connectivity_providers.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/photos/photo_providers.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/birthday_providers.dart';
import 'package:rounds/features/birthday/sign/birthday_sign_route.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/crew/crew_providers.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../support/fake_birthday_repository.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_limits_repository.dart';
import '../../support/fake_online_status.dart';
import '../../support/fake_time_zone.dart';

/// Noon Central on [day] of December 2026.
DateTime decNoon(int day) =>
    centralMidnight(CalendarDay(2026, 12, day)).add(const Duration(hours: 12));

/// Saturday, Dec 5: the plan is open and the card goes out on the 15th.
final beforeTheDay = decNoon(5);

/// Caleb's note on V2BdayCardSigned.
const calebWords = 'Happy birthday! Next round’s on me.';

/// The Usuals: Priya and the seven who can sign her card.
CrewGroup get theUsuals => CrewGroup(
  id: BdayPeople.theUsuals,
  name: 'The Usuals',
  ownerId: BdayPeople.caleb,
  members: [
    for (final (i, id) in [
      BdayPeople.caleb,
      BdayPeople.priya,
      BdayPeople.sam,
      BdayPeople.jordan,
      BdayPeople.alex,
      BdayPeople.dana,
      BdayPeople.marcus,
      BdayPeople.tess,
    ].indexed)
      CrewMember(
        id: id,
        firstName: BdayPeople.names[id]!,
        birthMonth: 1,
        birthDay: 1,
        role: i == 0 ? CrewRole.owner : CrewRole.member,
        joinedAt: DateTime.utc(2026),
        joinOrder: i,
      ),
  ],
);

/// Priya's plan before Caleb signs (V2BdayCard), on a fake that answers
/// as of [now].
FakeBirthdayRepository unsignedFake(DateTime now) =>
    FakeBirthdayRepository.priya(now: () => now);

/// Priya's plan once Caleb has signed (V2BdayCardSigned): five of seven.
FakeBirthdayRepository signedFake(DateTime now) {
  final fake = FakeBirthdayRepository.priya(now: () => now);
  fake.plans[BdayPeople.priyaPlan] = priyaPlan(
    signedCount: 5,
    youSigned: true,
    yourNote: calebWords,
  );
  fake.notesOf[BdayPeople.priyaPlan]!.add(
    BirthdayNote(
      authorId: BdayPeople.caleb,
      authorName: 'Caleb',
      words: calebWords,
      writtenAt: decNoon(4),
    ),
  );
  return fake;
}

/// Where the sign page sits: Crew, Priya's plan, then signing.
final signPath = AppRoutes.birthdaySign(AppRoutes.crew, BdayPeople.priyaPlan);

/// The plan page's stand-in under the sign page.
const planPageMarker = 'the plan page';

/// Opens Sign the group card as Caleb, with [birthdays] behind it, at
/// [now], on a phone [width] wide at [textScale], in [brightness].
Future<void> pumpSign(
  WidgetTester tester, {
  required FakeBirthdayRepository birthdays,
  DateTime? now,
  FakeOnlineStatus? online,
  CrewGroup? crew,
  Brightness brightness = Brightness.light,
  double width = 390,
  double textScale = 1,
  bool reduceMotion = false,
  bool settle = true,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 844);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: signPath,
    routes: [
      GoRoute(
        path: AppRoutes.crew,
        builder: (context, state) => const SizedBox.shrink(),
        routes: [
          GoRoute(
            path: AppRoutes.birthdayPlanPattern,
            builder: (context, state) =>
                const Center(child: Text(planPageMarker)),
            routes: [birthdaySignRoute()],
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  final theme = brightness == Brightness.light ? AppTheme.light : AppTheme.dark;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        birthdayRepositoryProvider.overrideWithValue(birthdays),
        currentPersonProvider.overrideWithValue(
          const SignedInPerson(id: BdayPeople.caleb),
        ),
        clockProvider.overrideWithValue(FakeClock(now ?? beforeTheDay)),
        phoneTimeZoneProvider.overrideWithValue(FakeTimeZone.central),
        limitsRepositoryProvider.overrideWithValue(FakeLimitsRepository()),
        onlineStatusProvider.overrideWithValue(online ?? FakeOnlineStatus()),
        crewGroupProvider.overrideWith((ref, id) async => crew ?? theUsuals),
        profilePhotoPathsProvider.overrideWith((ref) async => const {}),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: theme.copyWith(pageTransitionsTheme: appPageTransitions),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeListResolutionCallback: (phone, _) => appLocaleFor(phone),
        builder: (context, page) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: Scaffold(body: ToastHost(child: page!)),
        ),
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}
