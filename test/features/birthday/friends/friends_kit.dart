import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_provider.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/clock/time_zone_provider.dart';
import 'package:rounds/core/photos/photo_providers.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/birthday/chip_in/data/chip_in_repository.dart';
import 'package:rounds/features/birthday/chip_in/data/chip_in_repository_provider.dart';
import 'package:rounds/features/birthday/wishlist/data/wishlist_repository_provider.dart';
import 'package:rounds/features/money/pay_links.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../../support/fake_birthday_repository.dart';
import '../../../support/fake_chip_in_repository.dart';
import '../../../support/fake_clock.dart';
import '../../../support/fake_time_zone.dart';
import '../../../support/fake_wishlist_repository.dart';
import 'friends_world.dart' show jordanPlanId;

/// [child] alone on the light or dark theme, [width] wide, at noon Central
/// on [today], and no one's photo, so every face shows its initial: Part
/// B's cards and page, for their tests and goldens. With [scrolls] false
/// [child] is the page itself, which scrolls on its own; otherwise it sits
/// in a list with `space-4` round it. Jordan's plan has the boards' five
/// wishes, two taken, one of them Sam's (bday-2's Wishlist row), and
/// Marcus's gift chip-in, $140 of $220 (bday-3's Gift chip-in row).
Future<void> pumpFriendsPart(
  WidgetTester tester,
  Widget child, {
  CalendarDay today = const CalendarDay(2026, 12, 1),
  Brightness brightness = Brightness.light,
  double width = 390,
  double textScale = 1,
  bool scrolls = true,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 844);
  addTearDown(tester.view.reset);
  final clock = FakeClock(
    FakeTimeZone.central.momentAt(today, const ClockTime(12, 0)),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        clockProvider.overrideWithValue(clock),
        phoneTimeZoneProvider.overrideWithValue(FakeTimeZone.central),
        currentPersonProvider.overrideWithValue(null),
        profilePhotoPathsProvider.overrideWith((ref) async => const {}),
        wishlistRepositoryProvider.overrideWithValue(_jordansWishes()),
        chipInRepositoryProvider.overrideWithValue(_jordansChipIn()),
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
          body: scrolls
              ? ListView(
                  padding: const EdgeInsets.all(AppSpacing.space4),
                  children: [child],
                )
              : child,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Jordan's wishlist on [jordanPlanId], as Sam sees it: the boards' five,
/// the Cookbook taken by Alex and the Film camera by Sam.
FakeWishlistRepository _jordansWishes() {
  final fake = FakeWishlistRepository(caller: () => BdayPeople.sam);
  fake.lists[BdayPeople.jordan] = [...priyaWishes];
  fake.planPeople[jordanPlanId] = BdayPeople.jordan;
  fake.claims[(jordanPlanId, BdayWishes.cookbook)] = BdayPeople.alex;
  fake.claims[(jordanPlanId, BdayWishes.filmCamera)] = BdayPeople.sam;
  return fake;
}

/// Marcus's chip-in for Jordan's Stand mixer on [jordanPlanId], as Sam
/// sees it: the boards' five, Caleb in Jordan's place, $140 of $220.
FakeChipInRepository _jordansChipIn() {
  final fake = FakeChipInRepository(caller: () => BdayPeople.sam);
  fake.chipIns[jordanPlanId] = ChipIn(
    id: 'chip-in-$jordanPlanId',
    planId: jordanPlanId,
    organiserId: BdayPeople.marcus,
    organiserName: 'Marcus',
    gift: 'Stand mixer',
    link: 'https://example.com/stand-mixer',
    targetCents: 22000,
    payLinks: const PayLinks.none(),
    shares: [
      for (final share in priyaChipInShares)
        share.personId == BdayPeople.jordan
            ? ChipInShare(
                personId: BdayPeople.caleb,
                name: 'Caleb',
                amountCents: share.amountCents,
                paidAt: share.paidAt,
              )
            : share,
    ],
    youOrganise: false,
  );
  return fake;
}
