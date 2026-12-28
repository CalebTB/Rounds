// The Buy screen up to the moment Rounds+ is on (plus-1 Part B): what it
// says as it opens, the two plans, buying, and every way that ends short
// of the thank-you.
import 'dart:async';

import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/config/plus_buy_open.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/plus/buy/buy_header.dart';
import 'package:rounds/features/plus/buy/buy_outcome.dart';
import 'package:rounds/features/plus/buy/buy_photo_fan.dart';
import 'package:rounds/features/plus/buy/buy_plans.dart';
import 'package:rounds/features/plus/buy/buy_screen.dart';
import 'package:rounds/features/plus/pass/pass_failure.dart';
import 'package:rounds/features/plus/store/plus_store_event.dart';

import '../../../board_shots/board_world.dart';
import '../../../support/app_harness.dart';
import '../../../support/reachable.dart';
import '../../../support/real_font.dart';
import 'buy_test_kit.dart';

void main() {
  // As wide as on a phone, so it is laid out whole, as on the boards.
  setUpAll(loadRoboto);

  final close = find.byType(BuyClose);
  final restore = find.text(strings.plusBuyRestore);

  /// The Close that stands where the plans' button was.
  final closeButton = find.widgetWithText(AppButton, strings.sheetClose);

  /// Opens the page named [name] in the small print.
  void openPage(WidgetTester tester, String name) {
    TapGestureRecognizer? tap;
    for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
      text.text.visitChildren((span) {
        if (span is TextSpan && span.text == name && span.recognizer != null) {
          tap = span.recognizer! as TapGestureRecognizer;
        }
        return true;
      });
    }
    tap!.onTap!();
  }

  testWidgets('it says who gets it, what it brings and Apple’s two prices, '
      'yearly first', (tester) async {
    final world = BuyWorld();
    await world.open(tester);

    expect(find.text('One of you pays, all 7 of The Usuals get it.'), findsOne);
    for (final brings in [
      strings.plusBuyGetsPhotos,
      strings.plusBuyGetsTheme,
      strings.plusBuyGetsChats,
      strings.plusBuyGetsSearch,
      strings.plusBuyGetsRoom,
      strings.plusBuyGetsExtras,
    ]) {
      expect(find.text(brings), findsOne);
    }
    expect(find.text(r'$24.99 a year', findRichText: true), findsOne);
    expect(find.text(r'$2.99 a month', findRichText: true), findsOne);
    expect(find.text('Save 30%'), findsOne);
    expect(getYearly, findsOne);
    expect(
      find.textContaining('Renews every year', findRichText: true),
      findsOne,
    );
    expect(world.passes.started, [world.groupId]);
    expect(world.store.bought, isEmpty);
  });

  testWidgets('picking Monthly changes the button and the small print', (
    tester,
  ) async {
    final world = BuyWorld();
    await world.open(tester);
    await tester.tap(find.text(strings.plusBuyMonthly));
    await tester.pumpAndSettle();
    expect(getMonthly, findsOne);
    expect(find.text(strings.plusBuyGetYearly(r'$24.99')), findsNothing);
    expect(
      find.textContaining('Renews every month', findRichText: true),
      findsOne,
    );

    await tester.tap(getMonthly);
    await tester.pump();
    expect(world.store.bought, [
      (productId: 'plus.1.monthly', token: 'token-${world.groupId}'),
    ]);
    world.store.say(PlusStoreEvent.cancelled);
    await tester.pumpAndSettle();
    // What was picked stays picked.
    expect(getMonthly, findsOne);
  });

  testWidgets('a screen reader hears which plan is picked', (tester) async {
    final semantics = tester.ensureSemantics();
    await BuyWorld().open(tester);
    expect(
      tester.getSemantics(find.text(strings.plusBuyYearly)),
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(find.text(strings.plusBuyMonthly)),
      isSemantics(isSelected: false),
    );
    semantics.dispose();
  });

  testWidgets('with only one plan for sale, that one is picked and nothing '
      'is said to be saved', (tester) async {
    final world = BuyWorld()..store.yearly = null;
    await world.open(tester);
    expect(find.text(strings.plusBuyYearly), findsNothing);
    expect(find.textContaining('Save'), findsNothing);
    expect(getMonthly, findsOne);
  });

  testWidgets('until Apple answers, the button waits and takes no tap', (
    tester,
  ) async {
    final world = BuyWorld()..passes.hold = Completer<void>();
    await world.open(tester, settle: false);
    await tester.pump(AppDurations.durationSlow);
    expect(find.text(strings.plusBuyAsking), findsWidgets);
    expect(find.byType(SkeletonText), findsNWidgets(2));
    await tester.tap(find.byType(AppButton).last, warnIfMissed: false);
    await tester.pump();
    expect(world.store.bought, isEmpty);

    world.passes.hold!.complete();
    world.passes.hold = null;
    await tester.pumpAndSettle();
    expect(getYearly, findsOne);
  });

  testWidgets('Terms and Privacy open the website’s pages', (tester) async {
    final world = BuyWorld();
    await world.open(tester);
    openPage(tester, strings.plusBuyTerms);
    openPage(tester, strings.plusBuyPrivacy);
    expect(world.world.links.opened, [termsPage, privacyPage]);

    // One the phone couldn't open says so, with another try.
    world.world.links.opens = false;
    openPage(tester, strings.plusBuyTerms);
    await tester.pump();
    await tester.pump(AppDurations.durationSlow);
    expect(find.text(strings.settingsOpenFailed), findsOne);
    await tester.pumpAndSettle();
  });

  testWidgets('a short phone shows both plans as it opens, without the '
      'photos', (tester) async {
    await BuyWorld().open(
      tester,
      phone: const Phone(
        'short phone 375x667',
        Size(375, 667),
        FakeViewPadding(top: 20),
      ),
    );
    expect(find.byType(BuyPhotoFan), findsNothing);
    final bar = tester.getTopLeft(getYearly).dy;
    expect(tester.getBottomLeft(find.byType(BuyPlans)).dy, lessThan(bar));
  });

  testWidgets('a group whose Rounds+ ended reads when, and buys again', (
    tester,
  ) async {
    final world = BuyWorld()..ended();
    await world.open(tester);
    expect(find.text('It ended on Nov 15. Everything’s still here.'), findsOne);
    expect(getYearly, findsOne);
  });

  group('with no prices', () {
    testWidgets('Apple out of reach leaves one line and Try again', (
      tester,
    ) async {
      final world = BuyWorld()
        ..store.yearly = null
        ..store.monthly = null;
      await world.open(tester);
      expect(find.text(strings.plusBuyNoStore), findsOne);
      expect(find.byType(BuyPlans), findsNothing);
      expect(find.textContaining('Get Rounds+'), findsNothing);

      world.store.yearly = (price: r'$24.99', amount: 24.99);
      await tester.tap(find.text(strings.plusBuyTryAgain).first);
      await tester.pumpAndSettle();
      expect(find.text(strings.plusBuyNoStore), findsNothing);
      expect(getYearly, findsOne);
    });

    testWidgets('so does the server out of reach', (tester) async {
      final world = BuyWorld()
        ..passes.purchaseFailure = const PassFailure(PassFailureKind.offline);
      await world.open(tester);
      expect(find.text(strings.plusBuyNoStore), findsOne);
      expect(find.text(strings.plusBuyTryAgain), findsWidgets);
    });

    testWidgets('and a server that never answers, after ten seconds', (
      tester,
    ) async {
      final world = BuyWorld()..passes.hold = Completer<void>();
      await world.open(tester, settle: false);
      await tenSeconds(tester);
      expect(find.text(strings.plusBuyNoStore), findsOne);
      expect(find.text(strings.plusBuyTryAgain), findsWidgets);
    });

    testWidgets('no product left for this group says it didn’t go through, '
        'with Close', (tester) async {
      final world = BuyWorld()
        ..passes.purchaseFailure = const PassFailure(PassFailureKind.noSlot);
      await world.open(tester);
      expect(find.text(strings.plusBuyFailed), findsOne);
      expect(find.byType(BuyPlans), findsNothing);
      await tester.tap(closeButton);
      await tester.pumpAndSettle();
      expect(world.outcome, BuyOutcome.nothing);
    });
  });

  group('buying', () {
    testWidgets('asks the store once, dims the plans and says it is being '
        'turned on', (tester) async {
      final world = BuyWorld();
      await world.open(tester);
      await pay(tester);
      expect(world.store.bought, [
        (productId: 'plus.1.yearly', token: 'token-${world.groupId}'),
      ]);
      expect(find.text(strings.plusBuyTurningOn), findsWidgets);
      expect(
        paintedOpacity(tester, find.text(strings.plusBuyMonthly)),
        PlusBuyAmounts.plansWorking,
      );
      await tester.tap(find.text(strings.plusBuyMonthly), warnIfMissed: false);
      await tester.tap(find.byType(AppButton).last, warnIfMissed: false);
      await tester.pump();
      expect(world.store.bought, hasLength(1));
      expect(
        find.textContaining('Renews every year', findRichText: true),
        findsOne,
      );
    });

    testWidgets('cancelling changes nothing', (tester) async {
      final world = BuyWorld();
      await world.open(tester);
      await pay(tester);
      world.store.say(PlusStoreEvent.cancelled);
      await tester.pumpAndSettle();
      expect(getYearly, findsOne);
      expect(find.text(strings.plusBuyFailed), findsNothing);
      // And the ten seconds are over with it.
      await tenSeconds(tester);
      expect(find.text(strings.plusBuySlowTitle), findsNothing);
      expect(getYearly, findsOne);
    });

    testWidgets('a failure says nothing was charged, and the next try clears '
        'it', (tester) async {
      final world = BuyWorld();
      await world.open(tester);
      await pay(tester);
      world.store.say(PlusStoreEvent.failed);
      await tester.pumpAndSettle();
      expect(find.text(strings.plusBuyFailed), findsOne);
      expect(find.byType(BuyPlans), findsOne);

      await tester.tap(getYearly);
      await tester.pump();
      await tester.pump(AppDurations.durationSlow);
      expect(find.text(strings.plusBuyFailed).hitTestable(), findsNothing);
      expect(world.store.bought, hasLength(2));
      world.store.say(PlusStoreEvent.cancelled);
      await tester.pumpAndSettle();
    });

    testWidgets('a child’s purchase waits for a yes', (tester) async {
      final world = BuyWorld();
      await world.open(tester);
      await pay(tester);
      world.store.say(PlusStoreEvent.waiting);
      await tester.pumpAndSettle();
      expect(find.text(strings.plusBuyPendingTitle), findsOne);
      expect(find.byType(BuyPlans), findsNothing);
      await tenSeconds(tester);
      expect(find.text(strings.plusBuySlowTitle), findsNothing);
      await tester.tap(closeButton);
      await tester.pumpAndSettle();
      expect(world.outcome, BuyOutcome.nothing);
    });

    testWidgets('ten seconds after paying it lets go: you’ve paid, and it’s '
        'on its way', (tester) async {
      final world = BuyWorld();
      await world.open(tester);
      await pay(tester);
      await tester.pump(const Duration(seconds: 9));
      expect(find.text(strings.plusBuySlowTitle), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text(strings.plusBuySlowTitle), findsOne);
      expect(find.textContaining('help@roundsapp.net'), findsOne);
      expect(restore, findsOne);
      expect(find.byType(BuyPlans), findsNothing);
      await tester.tap(closeButton);
      await tester.pumpAndSettle();
      expect(world.outcome, BuyOutcome.nothing);
    });

    testWidgets('and it still turns into the thank-you when it comes', (
      tester,
    ) async {
      final world = BuyWorld();
      await world.open(tester);
      await pay(tester);
      await tenSeconds(tester);
      world.turnOn();
      await tester.pumpAndSettle();
      expect(find.text(strings.plusBuyDone), findsWidgets);
    });

    testWidgets('someone who has paid is never told there is nothing', (
      tester,
    ) async {
      final world = BuyWorld();
      await world.open(tester);
      await pay(tester);
      await tenSeconds(tester);
      await tester.tap(restore);
      await tester.pump();
      await tenSeconds(tester);
      expect(world.store.restores, 1);
      expect(find.text(strings.plusBuySlowTitle), findsOne);
      expect(find.text(strings.plusBuyNoneFound), findsNothing);

      await tester.tap(restore);
      await tester.pump();
      world.store.say(PlusStoreEvent.nothingToRestore);
      await tester.pumpAndSettle();
      expect(world.store.restores, 2);
      expect(find.text(strings.plusBuyNoneFound), findsNothing);
    });
  });

  group('someone has it already', () {
    testWidgets('a minute ago', (tester) async {
      final world = BuyWorld()
        ..turnOn(buyer: jordan)
        ..passes.purchaseFailure = const PassFailure(PassFailureKind.alreadyOn);
      await world.open(tester);
      expect(find.text('It’s on for all 7 of The Usuals.'), findsOne);
      expect(find.text('Rounds+ is on Jordan'), findsOne);
      expect(find.text(strings.plusBuyTakenNow), findsOne);
      expect(find.byType(BuyPlans), findsNothing);
      expect(restore, findsNothing);
      await tester.tap(closeButton);
      await tester.pumpAndSettle();
      expect(world.outcome, BuyOutcome.nothing);
    });

    for (final (since, says) in [
      (const Duration(hours: 3), strings.plusBuyTakenToday),
      (const Duration(days: 13), strings.plusBuyTakenOn('Nov 15')),
    ]) {
      testWidgets('or longer ago: "$says"', (tester) async {
        final world = BuyWorld();
        world
          ..turnOn(
            buyer: jordan,
            since: world.world.clock.now().subtract(since),
          )
          ..passes.purchaseFailure = const PassFailure(
            PassFailureKind.alreadyOn,
          );
        await world.open(tester);
        expect(find.text(says), findsOne);
      });
    }

    testWidgets('someone buys it while this screen is open', (tester) async {
      final world = BuyWorld();
      await world.open(tester);
      world.turnOn(buyer: jordan);
      await tester.pumpAndSettle();
      expect(find.text('Rounds+ is on Jordan'), findsOne);
      expect(find.text(strings.plusBuyDone), findsNothing);
      expect(world.closed, isFalse);
    });

    testWidgets('someone else’s turns on just as this person paid: not '
        '"nothing to pay", but the way to help', (tester) async {
      final world = BuyWorld();
      await world.open(tester);
      await pay(tester);
      world.turnOn(buyer: jordan);
      await tester.pumpAndSettle();
      expect(find.text(strings.plusBuySlowTitle), findsOne);
      expect(find.text(strings.plusBuyTakenNow), findsNothing);
    });

    testWidgets('the buyer reads that it is on them', (tester) async {
      final world = BuyWorld()
        ..turnOn()
        ..passes.purchaseFailure = const PassFailure(PassFailureKind.alreadyOn);
      await world.open(tester);
      expect(find.text(strings.plusBuyTakenYou), findsOne);
      expect(find.text(strings.plusBuyTakenPaid), findsOne);
    });
  });

  group('a phone that can’t buy', () {
    testWidgets('says to use an iPhone, with no price and no Restore', (
      tester,
    ) async {
      final world = BuyWorld(canBuy: false);
      await world.open(tester);
      expect(
        find.text('One of you gets it, all 7 of The Usuals have it.'),
        findsOne,
      );
      expect(find.text(strings.plusBuyOnlyIphoneTitle), findsOne);
      expect(find.textContaining(r'$'), findsNothing);
      expect(restore, findsNothing);
      expect(world.passes.started, isEmpty);
      await tester.tap(closeButton);
      await tester.pumpAndSettle();
      expect(world.outcome, BuyOutcome.nothing);
    });

    testWidgets('says who has it once someone does', (tester) async {
      final world = BuyWorld(canBuy: false);
      await world.open(tester);
      world.turnOn(buyer: jordan);
      await tester.pumpAndSettle();
      expect(find.text('Rounds+ is on Jordan'), findsOne);
    });
  });

  group('it says when it is up', () {
    PlusBuyUp? up(WidgetTester tester) => ProviderScope.containerOf(
      tester.element(find.byType(AppTabBar, skipOffstage: false)),
    ).read(plusBuyOpenProvider);

    testWidgets('from its first frame to all the way down', (tester) async {
      final world = BuyWorld();
      await world.open(tester);
      expect(up(tester)?.groupId, world.groupId);
      await tester.tap(close.first);
      await tester.pump();
      expect(up(tester), isNotNull);
      await tester.pumpAndSettle();
      await tester.pump(AppDurations.durationBase);
      expect(up(tester), isNull);
      expect(find.byType(BuyScreen), findsNothing);
      expect(world.outcome, BuyOutcome.nothing);
    });

    testWidgets('the phone’s own back too', (tester) async {
      final world = BuyWorld();
      await world.open(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.pump(AppDurations.durationBase);
      expect(find.byType(BuyScreen), findsNothing);
      expect(up(tester), isNull);
      expect(world.closed, isTrue);
      expect(world.outcome ?? BuyOutcome.nothing, BuyOutcome.nothing);
    });
  });
}
