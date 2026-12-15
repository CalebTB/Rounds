// How the split offer card leaves Home (money-1; Caleb, Dec 14, 2026: as a
// join request leaves, Motion 12 · Approve a request). Not this time
// slides it off, then its room folds and Coming up glides up into it; a
// split folds it away once Split the cost's Back has played; with Reduce
// Motion on it crossfades and nothing slides or waits.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/split/split_offers_controller.dart';
import 'package:rounds/features/split/split_providers.dart';
import 'package:rounds/features/split/split_repository.dart';

import '../../board_shots/board_world.dart';
import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import 'split_kit.dart';

/// How far Coming up's heading sits under Up next's: the card's room is
/// between them. (Measured apart, since the list may scroll as it folds.)
double gapUnder(WidgetTester tester) =>
    tester.getTopLeft(find.text(strings.homeComingUp)).dy -
    tester.getTopLeft(find.text(strings.homeUpNext.toUpperCase())).dy;

/// Home with Sam's offer for Taco night, scrolled to its buttons.
Future<BoardWorld> pumpOffer(WidgetTester tester) async {
  final world = BoardWorld();
  world.splits.put(offerOf(sam, groupId: world.groupId));
  await world.pump(tester);
  await tester.ensureVisible(buttonOf(strings.splitOfferNotThisTime));
  await tester.pumpAndSettle();
  return world;
}

/// The left edge of the card, while it shows.
double cardLeft(WidgetTester tester) => tester.getTopLeft(offerCards).dx;

void main() {
  setUpAll(loadRoboto);

  testWidgets('Not this time slides the card off toward the start, then '
      'its room folds and Coming up glides up', (tester) async {
    await pumpOffer(tester);
    final left = cardLeft(tester);
    final comingUpWas = gapUnder(tester);

    await tester.tap(buttonOf(strings.splitOfferNotThisTime));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(cardLeft(tester), lessThan(left));
    // Sliding, the room stays: nothing under it has moved.
    expect(gapUnder(tester), comingUpWas);

    await tester.pump(AppDurations.durationFast);
    await tester.pump(AppDurations.durationBase ~/ 2);
    final halfway = gapUnder(tester);
    expect(halfway, lessThan(comingUpWas));

    await tester.pumpAndSettle();
    expect(offerCards, findsNothing);
    expect(gapUnder(tester), lessThan(halfway));
  });

  testWidgets('after a split the card stays while Split the cost closes, '
      'then folds away without sliding', (tester) async {
    final world = await pumpOffer(tester);
    final left = cardLeft(tester);
    final comingUpWas = gapUnder(tester);
    final container = ProviderScope.containerOf(tester.element(offerCards));

    // The cost closed the offer on the server, and the phone saw the split.
    world.splits.costAdded('taco-night');
    container.read(closedSplitOffersProvider.notifier).split('taco-night');
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 2);
    expect(offerCards, findsOneWidget);
    expect(cardLeft(tester), left);
    expect(gapUnder(tester), comingUpWas);

    await tester.pump(AppDurations.durationBase);
    await tester.pump(AppDurations.durationBase ~/ 2);
    expect(gapUnder(tester), lessThan(comingUpWas));
    await tester.pumpAndSettle();
    expect(offerCards, findsNothing);
  });

  testWidgets('an offer gone from the server folds away at once', (
    tester,
  ) async {
    final world = await pumpOffer(tester);
    final comingUpWas = gapUnder(tester);
    final container = ProviderScope.containerOf(tester.element(offerCards));

    world.splits.costAdded('taco-night');
    container.invalidate(splitOffersProvider);
    await tester.pump();
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 2);
    expect(gapUnder(tester), lessThan(comingUpWas));
    await tester.pumpAndSettle();
    expect(offerCards, findsNothing);
  });

  testWidgets('with Reduce Motion on, Not this time crossfades the card '
      'away and nothing slides', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpOffer(tester);
    final left = cardLeft(tester);

    await tester.tap(buttonOf(strings.splitOfferNotThisTime));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(cardLeft(tester), left);
    final shown = tester
        .widgetList<Opacity>(
          find.ancestor(of: offerCards, matching: find.byType(Opacity)),
        )
        .fold(1.0, (all, fade) => all * fade.opacity);
    expect(shown, lessThan(1));

    await tester.pumpAndSettle();
    expect(offerCards, findsNothing);
  });

  testWidgets('a Not this time that fails slides the card back', (
    tester,
  ) async {
    final world = await pumpOffer(tester);
    final left = cardLeft(tester);
    world.splits.failure = MoneyFailureKind.offline;

    await tester.tap(buttonOf(strings.splitOfferNotThisTime));
    await tester.pumpAndSettle();
    expect(offerCards, findsOneWidget);
    expect(cardLeft(tester), left);
  });
}
