// What the Buy screen's tests share: Sam in The Usuals on the boards' day,
// a store and passes that do what a test says, and the way in.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/app_icon/app_icon_providers.dart';
import 'package:rounds/features/plus/buy/buy_outcome.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/store/plus_store.dart';

import '../../../board_shots/board_world.dart';
import '../../../support/app_harness.dart';
import '../../../support/fake_group_limits_repository.dart';
import '../../../support/fake_pass_repository.dart';
import '../../../support/fake_plus_store.dart';
import '../../../support/fake_time_zone.dart';

final termsPage = Uri.parse('https://example.com/terms');
final privacyPage = Uri.parse('https://example.com/privacy');

/// Sam's app, and the Buy screen over it for The Usuals.
class BuyWorld {
  BuyWorld({bool canBuy = true, TestPerson? me})
    : world = BoardWorld(me: me),
      store = FakePlusStore(canBuy: canBuy);

  final BoardWorld world;
  final FakePlusStore store;
  final passes = FakePassRepository();

  /// Whether this phone can swap its icon, as an iPhone can.
  bool swapsIcon = true;

  String get groupId => world.groupId;

  /// What the screen closed with, once it has.
  BuyOutcome? outcome;
  bool closed = false;

  late GoRouter router;

  /// Opens the app on Home, then the Buy screen over it. With [settle]
  /// false the screen has only just started to come up. [standIn] sells in
  /// place of [store].
  Future<void> open(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
    bool settle = true,
    PlusStore? standIn,
    List<Override> overrides = const [],
  }) async {
    await pumpApp(
      tester,
      auth: world.auth,
      crew: world.crew,
      events: world.events,
      money: world.money,
      clock: world.clock,
      timeZone: FakeTimeZone.central,
      links: world.links,
      eventPhotos: world.photos,
      groupLimits: world.groupLimits,
      passes: passes,
      plusStore: standIn ?? store,
      settingsLinks: (
        helpEmail: 'help@roundsapp.net',
        privacyPage: privacyPage,
        termsPage: termsPage,
      ),
      phone: phone,
      textScale: textScale,
      overrides: [
        appIconOfferedProvider.overrideWith((ref) async => swapsIcon),
        ...overrides,
      ],
    );
    router = GoRouter.of(tester.element(find.byType(AppTabBar)));
    unawaited(
      router.push<BuyOutcome>(AppRoutes.plusBuy(groupId)).then((said) {
        closed = true;
        outcome = said;
      }),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump();
    }
  }

  /// [buyer] has bought it: the server says so, and the phone hears.
  void turnOn({TestPerson? buyer, DateTime? since}) {
    final who = buyer ?? sam;
    passes.byGroup[groupId] = GroupPass(
      state: PassState.active,
      plan: PassPlan.yearly,
      buyerId: who.id,
      buyerName: who.firstName,
      isBuyer: who.id == world.auth.current?.id,
      buyerInGroup: true,
      renews: true,
      since: since ?? world.clock.now().subtract(const Duration(minutes: 1)),
    );
    world.groupLimits
      ..limits = fakePlusGroupLimits
      ..passChanged();
  }

  /// Its Rounds+ ended on Nov 15.
  void ended() => passes.byGroup[groupId] = GroupPass(
    state: PassState.lapsed,
    plan: PassPlan.yearly,
    buyerId: sam.id,
    buyerName: sam.firstName,
    isBuyer: true,
    buyerInGroup: true,
    until: DateTime.utc(2026, 11, 15, 18),
  );
}

/// The ten seconds the screen waits after paying, and after Restore.
Future<void> tenSeconds(WidgetTester tester) async {
  await tester.pump(LoadingTiming.giveUpAfter);
  await tester.pumpAndSettle();
}

/// The plan's button, with the two real prices.
final getYearly = find.text(strings.plusBuyGetYearly(r'$24.99')).first;
final getMonthly = find.text(strings.plusBuyGetMonthly(r'$2.99')).first;

/// Taps the plan's button: Apple's sheet has come and gone, and it is
/// being turned on. It never settles, as the button is working.
Future<void> pay(WidgetTester tester) async {
  await tester.ensureVisible(getYearly);
  await tester.pumpAndSettle();
  await tester.tap(getYearly);
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
}

/// This phone has Reduce Motion on, until the test ends.
void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Every haptic the phone is asked for, from here to the end of the test.
List<String?> hearHaptics(WidgetTester tester) {
  final haptics = <String?>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') {
      haptics.add(call.arguments as String?);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return haptics;
}
