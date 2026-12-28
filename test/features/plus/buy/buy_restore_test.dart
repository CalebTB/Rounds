// Restore on the Buy screen (plus-1 Part B): it brings Rounds+ back and
// closes with a toast, or says there was nothing to bring back.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/plus/buy/buy_outcome.dart';
import 'package:rounds/features/plus/buy/buy_plans.dart';
import 'package:rounds/features/plus/buy/buy_screen.dart';
import 'package:rounds/features/plus/store/plus_store_event.dart';

import '../../../board_shots/board_world.dart';
import '../../../support/app_harness.dart';
import '../../../support/reachable.dart';
import 'buy_test_kit.dart';

void main() {
  final restore = find.text(strings.plusBuyRestore);

  Future<BuyWorld> restoring(WidgetTester tester) async {
    final world = BuyWorld();
    await world.open(tester);
    await tester.tap(restore);
    await tester.pumpAndSettle();
    expect(world.store.restores, 1);
    return world;
  }

  testWidgets('while it asks it is dimmed, and nothing else is bought', (
    tester,
  ) async {
    final world = await restoring(tester);
    expect(paintedOpacity(tester, restore), PlusBuyAmounts.plansWorking);
    await tester.tap(restore, warnIfMissed: false);
    await tester.tap(getYearly);
    await tester.pump();
    expect(world.store.restores, 1);
    expect(world.store.bought, isEmpty);
    await tenSeconds(tester);
  });

  testWidgets('it closes with a toast once the group has it back', (
    tester,
  ) async {
    final world = await restoring(tester);
    world.turnOn();
    world.store.say(PlusStoreEvent.turnedOn);
    await tester.pump();
    await tester.pump(AppDurations.durationSlow);
    await tester.pump(AppDurations.durationSlow);
    expect(find.byType(BuyScreen), findsNothing);
    expect(world.outcome, BuyOutcome.restored);
    expect(find.text('Rounds+ is back on for The Usuals.'), findsOne);
    await tester.pumpAndSettle();
  });

  testWidgets('nothing to restore says so, and the plans stay', (tester) async {
    final world = await restoring(tester);
    world.store.say(PlusStoreEvent.nothingToRestore);
    await tester.pumpAndSettle();
    expect(find.text(strings.plusBuyNoneFound), findsOne);
    expect(find.byType(BuyPlans), findsOne);
    expect(paintedOpacity(tester, restore), 1);
    expect(world.closed, isFalse);
  });

  testWidgets('so does ten seconds with nothing for this group', (
    tester,
  ) async {
    final world = await restoring(tester);
    world.store.say(PlusStoreEvent.turnedOn);
    await tenSeconds(tester);
    expect(find.text(strings.plusBuyNoneFound), findsOne);
  });

  testWidgets('one that couldn’t ask says so, and still closes if it comes '
      'back later', (tester) async {
    final world = await restoring(tester);
    world.store.say(PlusStoreEvent.failed);
    await tester.pumpAndSettle();
    expect(find.text(strings.plusBuyNoStore), findsOne);
    expect(getYearly, findsOne);

    world.turnOn();
    await tester.pumpAndSettle();
    expect(find.byType(BuyScreen), findsNothing);
    expect(world.outcome, BuyOutcome.restored);
  });

  testWidgets('one the person stopped says nothing', (tester) async {
    final world = await restoring(tester);
    world.store.say(PlusStoreEvent.cancelled);
    await tester.pumpAndSettle();
    expect(find.text(strings.plusBuyNoneFound), findsNothing);
    expect(find.text(strings.plusBuyNoStore), findsNothing);
    expect(paintedOpacity(tester, restore), 1);
    await tenSeconds(tester);
    expect(find.text(strings.plusBuyNoneFound), findsNothing);
  });

  testWidgets('someone else buying meanwhile is not a restore', (tester) async {
    final world = await restoring(tester);
    world.turnOn(buyer: jordan);
    await tester.pumpAndSettle();
    expect(find.byType(BuyScreen), findsOne);
    expect(find.text('Rounds+ is on Jordan'), findsOne);
  });
}
