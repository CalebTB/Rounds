// Motion 25 · Starting up, with everything Home can hold: at a cold start
// the birthday cards (bday-1) and the host's split offers (money-1) hold
// unseen under the launch cover and rise with the rest of Home, rather
// than standing there while it rises around them (Caleb, Dec 22, 2026).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/launch/launch_providers.dart';
import 'package:rounds/core/launch/opening_cover.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/home/home_heads_up_card.dart';
import 'package:rounds/features/home/coming_up_section.dart';
import 'package:rounds/features/home/up_next_card.dart';
import 'package:rounds/features/split/split_offer_card.dart';

import '../../support/app_harness.dart';
import '../../support/fake_split_repository.dart';
import '../../support/fake_time_zone.dart';
import '../birthday/friends/friends_world.dart';
import '../split/split_kit.dart';
import 'home_support.dart';

/// Home's cards that must arrive together.
const cards = [UpNextCard, SplitOfferCard, HomeHeadsUpCard, ComingUpSection];

/// How clear [card] is drawn now, through every fade above it.
double clearness(WidgetTester tester, Type card) {
  final found = find.byType(card, skipOffstage: false);
  expect(found, findsOneWidget);
  return tester
      .widgetList<Opacity>(
        find.ancestor(
          of: found,
          matching: find.byType(Opacity, skipOffstage: false),
        ),
      )
      .fold(1, (all, fade) => all * fade.opacity);
}

void main() {
  testWidgets('a cold start holds every card on Home until the opening, '
      'then they all rise in', (tester) async {
    final world = friendsWorld();
    putPlan(
      world,
      jordanPlan(world.groupId),
      home: HeadsUp(jordanPlan(world.groupId)),
    );
    final splits = FakeSplitRepository()
      ..put(offerOf(sam, groupId: world.groupId));
    usePhone(tester, everydayPhone);
    final fakes =
        appOnFakes(
              auth: world.auth,
              crew: world.crew,
              events: world.events,
              birthdays: world.birthdays,
              splits: splits,
              clock: world.clock,
              timeZone: FakeTimeZone.central,
            )
            as ProviderScope;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...fakes.overrides,
          firstOpenProvider.overrideWithValue(false),
          startUpMotionProvider.overrideWithValue(true),
        ],
        child: fakes.child,
      ),
    );

    // Under the cover each card is built, and drawn clear.
    OpeningCover cover() => tester.widget(find.byType(OpeningCover));
    final held = <Type>{};
    await tester.pump();
    for (var i = 0; i < 100 && cover().open == 0; i++) {
      for (final card in cards) {
        if (find.byType(card, skipOffstage: false).evaluate().isEmpty) continue;
        held.add(card);
        expect(clearness(tester, card), 0, reason: '$card before the opening');
      }
      await tester.pump(AppDurations.durationStagger);
    }
    expect(cover().open, greaterThan(0));
    expect(held, cards.toSet());

    await tester.pumpAndSettle();
    for (final card in cards) {
      expect(clearness(tester, card), 1, reason: '$card once Home is in');
    }
  });
}
