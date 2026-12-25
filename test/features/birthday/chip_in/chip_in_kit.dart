import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/signed_in_person.dart';
import 'package:rounds/core/config/limits_providers.dart';
import 'package:rounds/core/connectivity/connectivity_providers.dart';
import 'package:rounds/core/links/link_providers.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/photos/photo_providers.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/birthday_providers.dart';
import 'package:rounds/features/birthday/chip_in/chip_in_route.dart';
import 'package:rounds/features/birthday/chip_in/chip_in_row.dart';
import 'package:rounds/features/birthday/chip_in/data/chip_in_repository_provider.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../../support/fake_birthday_repository.dart';
import '../../../support/fake_chip_in_repository.dart';
import '../../../support/fake_limits_repository.dart';
import '../../../support/fake_link_opener.dart';
import '../../../support/fake_online_status.dart';

/// Where the plan sits in these tests: the plan page is `bday-1`'s, so a
/// stand-in draws only the Gift chip-in row, at the plan's path in the
/// Events tab, which is where `EventTab.of` puts a page no tab's
/// navigator holds. The chip-in is pushed over it, as the join nests
/// `chipInRoute()` under the plan's route.
String get planPath =>
    AppRoutes.birthdayPlan(AppRoutes.events, BdayPeople.priyaPlan);

/// The chip-in's path over the plan.
String get chipInPath => chipInLocation(AppRoutes.events, BdayPeople.priyaPlan);

/// Everything the chip-in's screens read, on fakes: Priya's plan, the
/// chip-in ([chipIns], empty unless given), the limits, the links opened,
/// and who is signed in ([me], Caleb by default).
class ChipInWorld {
  ChipInWorld({
    String me = BdayPeople.caleb,
    FakeChipInRepository? chipIns,
    BirthdayPlan? plan,
    bool online = true,
  }) : _me = me,
       online = FakeOnlineStatus(online: online) {
    this.chipIns = chipIns ?? FakeChipInRepository(caller: () => _me);
    birthdays.plans[BdayPeople.priyaPlan] = plan ?? priyaPlan();
  }

  /// The boards' case, Jordan organising, five in, seen by [me].
  factory ChipInWorld.priya({String me = BdayPeople.caleb}) => ChipInWorld(
    me: me,
    chipIns: FakeChipInRepository.priya(caller: () => me),
  );

  final String _me;
  late final FakeChipInRepository chipIns;
  final birthdays = FakeBirthdayRepository();
  final links = FakeLinkOpener();
  final FakeOnlineStatus online;
}

/// [world]'s app at [at], [planPath] by default, on the light or dark
/// theme, [width] by [height] points at [textScale].
Future<void> pumpChipIn(
  WidgetTester tester,
  ChipInWorld world, {
  String? at,
  Brightness brightness = Brightness.light,
  double width = 390,
  double height = 844,
  double textScale = 1,
  bool reduceMotion = false,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, height);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: at ?? planPath,
    routes: [
      // The app's shell puts the tab's pages on a Scaffold's Material.
      ShellRoute(
        builder: (context, state, tab) => Scaffold(body: tab),
        routes: [
          GoRoute(
            path: AppRoutes.events,
            builder: (context, state) => const _PlanStandIn(),
            routes: [
              GoRoute(
                path: AppRoutes.birthdayPlanPattern,
                builder: (context, state) => const _PlanStandIn(),
                routes: [chipInRoute()],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (context, state) => const Scaffold(body: SizedBox.shrink()),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        chipInRepositoryProvider.overrideWithValue(world.chipIns),
        birthdayRepositoryProvider.overrideWithValue(world.birthdays),
        limitsRepositoryProvider.overrideWithValue(FakeLimitsRepository()),
        linkOpenerProvider.overrideWithValue(world.links),
        onlineStatusProvider.overrideWithValue(world.online),
        currentPersonProvider.overrideWithValue(SignedInPerson(id: world._me)),
        profilePhotoPathsProvider.overrideWith((ref) async => const {}),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        debugShowCheckedModeBanner: false,
        theme: brightness == Brightness.light ? AppTheme.light : AppTheme.dark,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeListResolutionCallback: (phone, _) => appLocaleFor(phone),
        builder: (context, page) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: ToastHost(child: page!),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The plan page's stand-in: the Gift chip-in row for Priya's plan, as
/// the page lays its rows out.
class _PlanStandIn extends ConsumerWidget {
  const _PlanStandIn();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(birthdayPlanProvider(BdayPeople.priyaPlan)).value;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.space4),
          children: [if (plan != null) ChipInRow(plan: plan)],
        ),
      ),
    );
  }
}
