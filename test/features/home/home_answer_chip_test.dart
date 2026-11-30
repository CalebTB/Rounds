// Home's answer chip and date tile as Motion 5's Home card draws them
// ("On Home the choices fold, chip lands"): answering lands the chip, its
// pill popping in while its words fade in at full size; changing your
// answer recolours the same chip; the date tile eases to its answered
// colours; and the chip lays out at its own height, so the card doesn't
// grow, while it still takes taps from its tap-min square. With Reduce
// Motion on nothing scales. On fake repositories through the real app.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/coming_up_card.dart';
import 'package:rounds/features/home/up_next_card.dart';
import 'package:rounds/features/home/up_next_footer.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../events/events_support.dart';
import 'home_support.dart';

/// Friendsgiving, Sam going, as Up next; Pizza + Mario Kart, Sam going,
/// and the Holiday party, waiting on Sam, under Coming up.
EventsWorld world() => EventsWorld.of(sam, [sam, jordan, alex])
  ..add(
    'Friendsgiving',
    central(saturday, 17),
    answers: {sam: RsvpResponse.going, jordan: RsvpResponse.going},
  )
  ..add(
    'Pizza + Mario Kart',
    central(december(3), 19),
    answers: {sam: RsvpResponse.going, alex: RsvpResponse.going},
  )
  ..add('Holiday party', central(december(12), 20));

Finder card(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(ComingUpCard));

Finder chipIn(Finder card) =>
    find.descendant(of: card, matching: find.byType(AppChip));

Finder choiceIn(Finder card, String label) => find.descendant(
  of: find.descendant(of: card, matching: find.byType(AppChoice<RsvpResponse>)),
  matching: find.text(label),
);

/// The landing pill's scale, or null when nothing in [chip] scales a pill.
double? pillScale(WidgetTester tester, Finder chip) {
  final pills = find.descendant(
    of: chip,
    matching: find.byWidgetPredicate(
      (widget) => widget is Transform && widget.child is DecoratedBox,
    ),
  );
  if (pills.evaluate().isEmpty) return null;
  return tester.widget<Transform>(pills.first).transform.entry(0, 0);
}

Color? pillColour(WidgetTester tester, Finder chip) {
  final box = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: chip,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).borderRadius ==
                    BorderRadius.circular(AppRadii.radiusPill),
          ),
        )
        .first,
  );
  return (box.decoration as BoxDecoration).color;
}

Color? tileGround(WidgetTester tester, Finder card) {
  final box = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: find.descendant(of: card, matching: find.byType(DateTile)),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return (box.decoration as BoxDecoration).color;
}

void main() {
  setUpAll(loadRoboto);
  const colours = AppColors.light;

  testWidgets('answering lands the chip: the pill pops from nothing on '
      'ease-pop in duration-fast while the words fade in at full size; the '
      'date tile eases to its answered colours', (tester) async {
    await world().pump(tester);
    final party = card('Holiday party');
    expect(tileGround(tester, party), colours.coralTint);

    await tester.tap(choiceIn(party, strings.eventRsvpMaybe));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 4);
    final chip = chipIn(party);
    expect(tester.widget<AppChip>(chip).label, strings.eventChipMaybe);
    final words = find.descendant(
      of: chip,
      matching: find.text(strings.eventChipMaybe),
    );
    final midSize = tester.getSize(words);
    expect(pillScale(tester, chip), inExclusiveRange(0, 1));
    final fade = tester.widget<Opacity>(
      find.ancestor(of: words, matching: find.byType(Opacity)).first,
    );
    expect(fade.opacity, inExclusiveRange(0, 1));
    final tile = tileGround(tester, party);
    expect(tile, isNot(colours.coralTint));
    expect(tile, isNot(colours.bg));

    await tester.pumpAndSettle();
    expect(pillScale(tester, chip), closeTo(1, 0.001));
    expect(tester.getSize(words), midSize, reason: 'text never scales');
    expect(tileGround(tester, party), colours.bg);
  });

  testWidgets('changing your answer recolours the same chip over '
      'duration-fast, with no pop', (tester) async {
    await world().pump(tester);
    final pizza = card('Pizza + Mario Kart');
    final before = tester.element(chipIn(pizza));
    expect(pillColour(tester, chipIn(pizza)), colours.mintTint);

    await tester.tap(chipIn(pizza));
    await tester.pumpAndSettle();
    await tester.tap(choiceIn(pizza, strings.eventRsvpMaybe));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    final chip = chipIn(pizza);
    expect(tester.element(chip), same(before), reason: 'not swapped');
    expect(tester.widget<AppChip>(chip).label, strings.eventChipMaybe);
    expect(pillScale(tester, chip), closeTo(1, 0.001), reason: 'no pop');
    final mid = pillColour(tester, chip);
    expect(mid, isNot(colours.mintTint));
    expect(mid, isNot(colours.sunnyTint));

    await tester.pumpAndSettle();
    expect(pillColour(tester, chip), colours.sunnyTint);
  });

  testWidgets('a chip on Home is laid out as drawn: the footer and the card '
      'keep their height when you answer, and the chip still takes taps from '
      'its tap-min square', (tester) async {
    final w = EventsWorld.of(sam, [sam, jordan])
      ..add(
        'Friendsgiving',
        central(saturday, 17),
        answers: {jordan: RsvpResponse.going},
      );
    await w.pump(tester);
    final upNext = find.byType(UpNextCard);
    final footer = find.byType(UpNextFooter);
    final replyFooter = tester.getSize(footer).height;

    await tester.tap(choiceIn(upNext, strings.eventRsvpGoing));
    await tester.pumpAndSettle();
    final chip = tester.getRect(chipIn(upNext));
    expect(chip.height, closeTo(AppSizes.chipMd, 0.5));
    expect(tester.getSize(footer).height, closeTo(replyFooter, 0.5));
    expect(tester.getSize(footer).height, lessThan(AppSizes.tapMin));

    // Just past the pill, inside its tap-min square, past the footer.
    final slop = (AppSizes.tapMin - chip.height) / 2;
    await tester.tapAt(chip.topCenter - Offset(0, slop - 1));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: upNext,
        matching: find.byType(AppChoice<RsvpResponse>),
      ),
      findsOneWidget,
      reason: 'the chip opened the choices',
    );
  });

  for (final scale in phoneTextScales) {
    testWidgets('a tappable Coming up chip is as tall as the Reply chip, '
        'which isn\'t tapped, at ${scale}x text', (tester) async {
      await world().pump(tester, textScale: scale);
      final going = tester.getSize(chipIn(card('Pizza + Mario Kart')));
      final reply = tester.getSize(chipIn(card('Holiday party')));
      expect(tester.widget<AppChip>(chipIn(card('Holiday party'))).onTap, null);
      expect(going.height, closeTo(reply.height, 0.5));
      if (scale == 1) expect(going.height, closeTo(AppSizes.chipSm, 0.5));
    });
  }

  testWidgets('with Reduce Motion on, Reply crossfades to your answer and '
      'nothing scales', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await world().pump(tester);
    final party = card('Holiday party');
    await tester.tap(choiceIn(party, strings.eventRsvpMaybe));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    final chips = chipIn(party);
    expect(chips, findsNWidgets(2), reason: 'Reply and Maybe crossfade');
    for (final chip in [chips.first, chips.last]) {
      final pill = pillScale(tester, chip);
      if (pill != null) expect(pill, 1);
    }
    await tester.pumpAndSettle();
    expect(chipIn(party), findsOneWidget);
    expect(tester.widget<AppChip>(chipIn(party)).label, strings.eventChipMaybe);
  });
}
