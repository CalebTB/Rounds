// What one person leaves behind when they sign out and someone else signs
// in on the same phone (fix/sign-out-leftovers, Caleb, Dec 20, 2026):
// nothing of the first person's shows for the next, not even for a frame
// while the next one's own reads are on their way.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/birthday_providers.dart';
import 'package:rounds/features/birthday/chip_in/chip_in_providers.dart';
import 'package:rounds/features/birthday/home/home_heads_up_card.dart';
import 'package:rounds/features/birthday/home/planned_birthdays.dart';
import 'package:rounds/features/birthday/wishlist/state/my_wishlist_controller.dart';
import 'package:rounds/features/birthday/wishlist/state/plan_wishlist_controller.dart';
import 'package:rounds/features/birthday/wishlist/state/wishlist_providers.dart';
import 'package:rounds/features/groups/my_groups.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/money/money_nudge_controller.dart';
import 'package:rounds/features/money/money_providers.dart';
import 'package:rounds/features/money/money_repository.dart';
import 'package:rounds/features/money/money_scope.dart';
import 'package:rounds/features/one_offs/my_one_offs.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';
import 'package:rounds/features/split/split_offer_card.dart';
import 'package:rounds/features/split/split_offers_controller.dart';
import 'package:rounds/features/split/split_providers.dart';
import 'package:rounds/features/tour/offer/tour_offer_group.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_split_repository.dart';
import '../../support/fake_time_zone.dart';
import '../birthday/friends/friends_world.dart';
import '../home/home_support.dart' show alex, jordan, sam;
import '../split/split_kit.dart' show offerOf;

/// The next frames after a sign-in, one at a time, failing on the first
/// that shows [leftover].
Future<void> expectNeverShown(WidgetTester tester, Finder leftover) async {
  for (var frame = 0; frame < 60; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
    expect(leftover, findsNothing, reason: 'frame $frame');
  }
  await tester.pumpAndSettle();
  expect(leftover, findsNothing);
}

/// Takes every nudge; nothing else is asked of it here.
class _NudgesLand implements MoneyRepository {
  @override
  Future<void> nudge(String personId, MoneyScope scope) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('Sam signs out and Jordan signs in on the same phone: Home '
      'never shows Jordan the plan for his own birthday, or Sam\'s split '
      'offer', (tester) async {
    final world = friendsWorld();
    putPlan(
      world,
      jordanPlan(world.groupId),
      home: HeadsUp(jordanPlan(world.groupId)),
    );
    final splits = FakeSplitRepository(
      offers: [offerOf(sam, groupId: world.groupId)],
    );
    await pumpApp(
      tester,
      auth: world.auth,
      crew: world.crew,
      events: world.events,
      birthdays: world.birthdays,
      splits: splits,
      clock: world.clock,
      timeZone: FakeTimeZone.central,
    );
    // Sam's Home: Jordan's plan, and the split offer for Sam's taco night.
    expect(find.byType(HomeHeadsUpCard), findsOneWidget);
    expect(find.byType(SplitOfferCard), findsOneWidget);

    world.auth.emit(null);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);

    // As the server answers Jordan: his own plan is kept from him, and the
    // offer is Sam's alone.
    world.birthdays.home[world.groupId] = [];
    splits.costAdded('taco-night');
    world.auth.emit(jordan);
    await expectNeverShown(tester, find.byType(HomeHeadsUpCard));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(SplitOfferCard), findsNothing);
  });

  test('every read of the signed-in person\'s birthdays, wishlists, split '
      'offers, groups and one-offs lets go once nothing shows it, so none '
      'outlives a sign-out', () {
    final reads = <String, ProviderOrFamily>{
      'homeBirthdays': homeBirthdaysProvider,
      'plannedBirthdayPeople': plannedBirthdayPeopleProvider,
      'openBirthdayPlans': openBirthdayPlansProvider,
      'birthdayPlan': birthdayPlanProvider,
      'birthdayNotes': birthdayNotesProvider,
      'myBirthdayCards': myBirthdayCardsProvider,
      'chipIn': chipInProvider,
      'myWishlist': myWishlistProvider,
      'myWishlistController': myWishlistControllerProvider,
      'shownMyWishlist': shownMyWishlistProvider,
      'planWishlist': planWishlistProvider,
      'planWishlistController': planWishlistControllerProvider,
      'shownPlanWishlist': shownPlanWishlistProvider,
      'splitOffers': splitOffersProvider,
      'closedSplitOffers': closedSplitOffersProvider,
      'myGroups': myGroupsProvider,
      'myOneOffs': myOneOffsProvider,
      'tourOfferGroup': tourOfferGroupProvider,
    };
    for (final MapEntry(key: name, value: read) in reads.entries) {
      expect(read.isAutoDispose, isTrue, reason: name);
    }
  });

  group('kept for as long as the app runs, but only for one person', () {
    ProviderContainer signedIn(FakeAuth auth) {
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(auth),
          moneyRepositoryProvider.overrideWithValue(_NudgesLand()),
          moneyScopeProvider.overrideWithValue(
            const MoneyScope.group('the-usuals'),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('nudges sent: Sam\'s "Nudged today" isn\'t Jordan\'s', () async {
      final auth = FakeAuth.signedInAs(sam);
      final container = signedIn(auth);
      container.listen(moneyNudgesProvider, (_, _) {});
      await container.read(moneyNudgesProvider.notifier).send(alex.id);
      expect(container.read(moneyNudgesProvider).sent, {alex.id});

      auth.emit(null);
      await pumpEventQueue();
      auth.emit(jordan);
      await pumpEventQueue();
      expect(container.read(moneyNudgesProvider), const MoneyNudges());
    });
  });
}
