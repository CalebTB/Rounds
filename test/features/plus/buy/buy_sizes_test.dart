// Every state of the Buy screen on the smallest, everyday and largest
// phones, at every text size, light and dark (plus-1 Part B, "Done when"
// 9): nothing overflows, no word breaks, and everything can be reached.
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/plus/pass/pass_failure.dart';
import 'package:rounds/features/plus/store/plus_store_event.dart';

import '../../../board_shots/board_world.dart';
import '../../../support/app_harness.dart';
import '../../../support/reachable.dart';
import '../../../support/real_font.dart';
import '../../events/events_support.dart';
import 'buy_test_kit.dart';

typedef _Way = Future<void> Function(WidgetTester tester, BuyWorld world);

/// Gets to a state once the screen is open, the words each must show, and
/// what is set up before it opens.
typedef _State = ({
  void Function(BuyWorld world)? before,
  _Way? then,
  List<String> says,
  String button,
});

Future<void> _payThen(
  WidgetTester tester,
  BuyWorld world,
  PlusStoreEvent said,
) async {
  await pay(tester);
  world.store.say(said);
  await tester.pumpAndSettle();
}

final _states = <String, _State>{
  'V2PlusBuy': (
    before: null,
    then: null,
    says: [strings.plusBuyGetsPhotos, strings.plusBuyGetsExtrasDetail],
    button: strings.plusBuyGetYearly(r'$24.99'),
  ),
  'V2PlusBuyMonthly': (
    before: null,
    then: (tester, world) async {
      await tester.ensureVisible(find.text(strings.plusBuyMonthly));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.plusBuyMonthly));
      await tester.pumpAndSettle();
    },
    says: [strings.plusBuyMonthly, strings.plusBuyYearly],
    button: strings.plusBuyGetMonthly(r'$2.99'),
  ),
  'V2PlusBuyFailed': (
    before: null,
    then: (tester, world) => _payThen(tester, world, PlusStoreEvent.failed),
    says: [strings.plusBuyFailed],
    button: strings.plusBuyGetYearly(r'$24.99'),
  ),
  'V2PlusBuySlow': (
    before: null,
    then: (tester, world) async {
      await pay(tester);
      await tenSeconds(tester);
    },
    says: [strings.plusBuySlowTitle, strings.plusBuySlowDetail],
    button: strings.sheetClose,
  ),
  'V2PlusBuyPending': (
    before: null,
    then: (tester, world) => _payThen(tester, world, PlusStoreEvent.waiting),
    says: [strings.plusBuyPendingTitle, strings.plusBuyPendingDetail],
    button: strings.sheetClose,
  ),
  'V2PlusTaken': (
    before: (world) => world
      ..turnOn(buyer: jordan)
      ..passes.purchaseFailure = const PassFailure(PassFailureKind.alreadyOn),
    then: null,
    says: ['Rounds+ is on Jordan', strings.plusBuyTakenNow],
    button: strings.sheetClose,
  ),
  'V2PlusRestoreNone': (
    before: null,
    then: (tester, world) async {
      await tester.tap(find.text(strings.plusBuyRestore));
      await tester.pump();
      world.store.say(PlusStoreEvent.nothingToRestore);
      await tester.pumpAndSettle();
    },
    says: [strings.plusBuyNoneFound],
    button: strings.plusBuyGetYearly(r'$24.99'),
  ),
  'V2PlusBuyAgain': (
    before: (world) => world.ended(),
    then: null,
    says: ['It ended on Nov 15. Everything’s still here.'],
    button: strings.plusBuyGetYearly(r'$24.99'),
  ),
  'V2PlusDroidBuy': (
    before: (world) => world.store.canBuy = false,
    then: null,
    says: [strings.plusBuyOnlyIphoneTitle],
    button: strings.sheetClose,
  ),
  'no App Store': (
    before: (world) => world.store
      ..yearly = null
      ..monthly = null,
    then: null,
    says: [strings.plusBuyNoStore],
    button: strings.plusBuyTryAgain,
  ),
  'V2PlusThanks': (
    before: (world) => world.world.add(
      'Bonfire night',
      central(const CalendarDay(2026, 11, 14), 19),
    ),
    then: (tester, world) async {
      await pay(tester);
      world.turnOn();
      await tester.pumpAndSettle();
    },
    says: [strings.plusBuyFirstPhotos, strings.plusBuyFirstIconDetail],
    button: strings.plusBuyDone,
  ),
};

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
    await loadDisplayFont();
  });

  for (final MapEntry(key: name, value: state) in _states.entries) {
    for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
      for (final scale in phoneTextScales) {
        testWidgets('$name holds on the ${phone.name} at ${scale}x text', (
          tester,
        ) async {
          // Light and dark in turn: they share their sizes, and each
          // state is seen in both.
          if (scale == 2) {
            tester.platformDispatcher.platformBrightnessTestValue =
                Brightness.dark;
            addTearDown(
              tester.platformDispatcher.clearPlatformBrightnessTestValue,
            );
          }
          final world = BuyWorld();
          state.before?.call(world);
          await world.open(tester, phone: phone, textScale: scale);
          await state.then?.call(tester, world);
          expect(tester.takeException(), isNull);
          for (final said in state.says) {
            await expectReachable(tester, find.text(said), tappable: false);
          }
          await expectReachable(
            tester,
            find.widgetWithText(AppButton, state.button),
            whole: true,
          );
          expectNoBrokenWords(tester);
        }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
      }
    }
  }
}
