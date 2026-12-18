// bday-3, the join: the gift chip-in (Part B) sits under the plan page in
// the app, so the plan's Gift chip-in row and a wish's "The group's
// chip-in" (Part C) each open it over the plan, and Back returns to the
// plan. Done when 1 to 6 joined, on the app with fakes.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/chip_in/chip_in_route.dart';
import 'package:rounds/features/birthday/chip_in/chip_in_row.dart';
import 'package:rounds/features/birthday/chip_in/chip_in_screen.dart';
import 'package:rounds/features/birthday/chip_in/data/chip_in_repository.dart';
import 'package:rounds/features/birthday/plan/birthday_plan_screen.dart';
import 'package:rounds/features/birthday/wishlist/wishlist_row.dart';
import 'package:rounds/features/money/pay_links.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_chip_in_repository.dart';
import '../../../support/fake_wishlist_repository.dart';
import '../../../support/router_path.dart';
import '../../home/home_support.dart';
import '../friends/friends_before_the_day_test.dart' show onPlan, tapButton;
import '../friends/friends_world.dart';

const _mixerLink = 'https://example.com/stand-mixer';

/// [finder] on the chip-in only.
Finder onChipIn(Finder finder) =>
    find.descendant(of: find.byType(ChipInScreen), matching: finder);

/// Sam's app two weeks before Jordan's birthday: Alex's chip-in for the
/// Stand mixer on Jordan's plan, which is also on his wishlist.
Future<void> _pump(WidgetTester tester) async {
  final world = friendsWorld();
  final plan = jordanPlan(world.groupId);
  putPlan(world, plan, home: HeadsUp(plan));
  final chipIns = FakeChipInRepository(caller: () => world.auth.current?.id);
  chipIns.chipIns[jordanPlanId] = ChipIn(
    id: 'chip-in-jordan',
    planId: jordanPlanId,
    organiserId: alex.id,
    organiserName: alex.firstName,
    gift: 'Stand mixer',
    link: _mixerLink,
    targetCents: 22000,
    payLinks: const PayLinks.none(),
    shares: const [],
    youOrganise: false,
  );
  final wishlists = FakeWishlistRepository(
    caller: () => world.auth.current?.id,
  );
  wishlists.lists[jordan.id] = [...priyaWishes];
  wishlists.planPeople[jordanPlanId] = jordan.id;
  wishlists.chipInLinks[jordanPlanId] = _mixerLink;
  await pumpApp(
    tester,
    auth: world.auth,
    crew: world.crew,
    events: world.events,
    birthdays: world.birthdays,
    wishlists: wishlists,
    chipIns: chipIns,
    clock: world.clock,
  );
  await tapButton(tester, strings.birthdayOpenPlan);
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the plan\'s Gift chip-in row opens the chip-in over the '
      'plan, and Back returns to it', (tester) async {
    await _pump(tester);
    await _tap(tester, onPlan(find.byType(ChipInRow)).hitTestable());

    expect(routerPath(tester), chipInLocation(AppRoutes.home, jordanPlanId));
    expect(onChipIn(find.text('Stand mixer')), findsOneWidget);

    await tester.tap(onChipIn(find.text('Jordan’s birthday')).first);
    await tester.pumpAndSettle();
    expect(
      routerPath(tester),
      AppRoutes.birthdayPlan(AppRoutes.home, jordanPlanId),
    );
    expect(find.byType(BirthdayPlanScreen), findsOneWidget);
  });

  testWidgets('a wish\'s "The group\'s chip-in" opens the chip-in over the '
      'plan', (tester) async {
    await _pump(tester);
    await _tap(tester, onPlan(find.byType(WishlistRow)).hitTestable());
    await _tap(tester, find.text(strings.wishlistGroupChipIn).hitTestable());

    expect(routerPath(tester), chipInLocation(AppRoutes.home, jordanPlanId));
    expect(onChipIn(find.text('Stand mixer')), findsOneWidget);
  });
}
