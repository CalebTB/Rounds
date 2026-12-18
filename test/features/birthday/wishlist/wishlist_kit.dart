// The wishlist's screens (bday-2, Part B) on fakes, as V2BdayWish,
// V2BdayWishMine and V2BdayPlan draw them: Caleb, a friend of Priya's in
// The Usuals, reading her wishlist under a plan page stand-in in the Crew
// tab, so Back has somewhere to go; and Caleb's own wishlist on its own.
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
import 'package:rounds/core/links/link_providers.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/birthday/birthday_providers.dart';
import 'package:rounds/features/birthday/plan/plan_rows.dart';
import 'package:rounds/features/birthday/wishlist/data/wishlist_repository_provider.dart';
import 'package:rounds/features/birthday/wishlist/wishlist_route.dart';
import 'package:rounds/features/birthday/wishlist/yours/your_wishlist.dart';
import 'package:rounds/features/event/event_tab.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../../support/fake_birthday_repository.dart';
import '../../../support/fake_clock.dart';
import '../../../support/fake_limits_repository.dart';
import '../../../support/fake_link_opener.dart';
import '../../../support/fake_time_zone.dart';
import '../../../support/fake_wishlist_repository.dart';

/// Noon Central on Saturday, Dec 5: Priya's plan is open, her birthday
/// ten days off.
final beforeTheDay = centralMidnight(
  const CalendarDay(2026, 12, 5),
).add(const Duration(hours: 12));

/// The English strings.
final strings = lookupAppLocalizations(const Locale('en'));

/// Where Priya's wishlist sits: Crew, her plan, then the wishlist.
final wishlistPath = birthdayWishlistPath(AppRoutes.crew, BdayPeople.priyaPlan);

/// Where Priya's plan sits in Crew.
final planPath = AppRoutes.birthdayPlan(AppRoutes.crew, BdayPeople.priyaPlan);

/// The plan page under the wishlist: its rows ([birthdayPlanRows]) for
/// Priya's plan, standing in for bday-1's page, in the Crew tab.
class PlanStandIn extends StatelessWidget {
  const PlanStandIn({super.key});

  @override
  Widget build(BuildContext context) => EventTabScope(
    tab: EventTab.crew,
    child: Scaffold(
      body: ListView(
        children: [
          for (final row in birthdayPlanRows)
            Builder(builder: (context) => row(context, priyaPlan())),
        ],
      ),
    ),
  );
}

/// Opens [at] (Priya's wishlist by default, or her plan's stand-in) as
/// [caller], with [wishlists] behind it, on a phone [width] wide at
/// [textScale], in [brightness]. [planRoutes] go under the plan beside the
/// wishlist's, such as a stand-in for the chip-in (bday-3, Part C).
Future<void> pumpWishlist(
  WidgetTester tester, {
  required FakeWishlistRepository wishlists,
  String? at,
  String caller = BdayPeople.caleb,
  FakeBirthdayRepository? birthdays,
  FakeLinkOpener? links,
  Brightness brightness = Brightness.light,
  double width = 390,
  double textScale = 1,
  bool reduceMotion = false,
  bool settle = true,
  List<RouteBase> planRoutes = const [],
}) async {
  final router = GoRouter(
    initialLocation: at ?? wishlistPath,
    routes: [
      GoRoute(
        path: AppRoutes.crew,
        builder: (context, state) => const SizedBox.shrink(),
        routes: [
          GoRoute(
            path: AppRoutes.birthdayPlanPattern,
            builder: (context, state) => const PlanStandIn(),
            routes: [birthdayWishlistRoute(), ...planRoutes],
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await _pump(
    tester,
    wishlists: wishlists,
    caller: caller,
    birthdays: birthdays,
    links: links,
    brightness: brightness,
    width: width,
    textScale: textScale,
    reduceMotion: reduceMotion,
    router: router,
  );
  if (settle) await tester.pumpAndSettle();
}

/// Lets a toast that leaves on its own show: one frame for the change to
/// answer, one to start the toast, then its way in.
Future<void> showToast(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
}

/// Your wishlist's section alone, as [caller] (Caleb by default), on the
/// screen's background with its margins, in a scroll.
Future<void> pumpYourWishlist(
  WidgetTester tester, {
  required FakeWishlistRepository wishlists,
  String caller = BdayPeople.caleb,
  FakeLimitsRepository? limits,
  Brightness brightness = Brightness.light,
  double width = 390,
  double textScale = 1,
  bool settle = true,
}) async {
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => Scaffold(
          body: ListView(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.space4),
            children: const [ContentMargins(child: YourWishlist())],
          ),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await _pump(
    tester,
    wishlists: wishlists,
    caller: caller,
    limits: limits,
    brightness: brightness,
    width: width,
    textScale: textScale,
    router: router,
  );
  if (settle) await tester.pumpAndSettle();
}

Future<void> _pump(
  WidgetTester tester, {
  required FakeWishlistRepository wishlists,
  required String caller,
  required GoRouter router,
  FakeBirthdayRepository? birthdays,
  FakeLinkOpener? links,
  FakeLimitsRepository? limits,
  Brightness brightness = Brightness.light,
  double width = 390,
  double textScale = 1,
  bool reduceMotion = false,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 844);
  addTearDown(tester.view.reset);
  final theme = brightness == Brightness.light ? AppTheme.light : AppTheme.dark;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        wishlistRepositoryProvider.overrideWithValue(wishlists),
        birthdayRepositoryProvider.overrideWithValue(
          birthdays ??
              FakeBirthdayRepository.priya(
                caller: () => caller,
                now: () => beforeTheDay,
              ),
        ),
        currentPersonProvider.overrideWithValue(SignedInPerson(id: caller)),
        clockProvider.overrideWithValue(FakeClock(beforeTheDay)),
        phoneTimeZoneProvider.overrideWithValue(FakeTimeZone.central),
        limitsRepositoryProvider.overrideWithValue(
          limits ?? FakeLimitsRepository(),
        ),
        linkOpenerProvider.overrideWithValue(links ?? FakeLinkOpener()),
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
}

/// The boards' case as [caller] sees it.
FakeWishlistRepository boardsFake({String caller = BdayPeople.caleb}) =>
    FakeWishlistRepository.boards(caller: () => caller);
