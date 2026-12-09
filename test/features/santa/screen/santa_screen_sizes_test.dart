// The Secret Santa screen and its card on the event page hold on the
// smallest and the largest phone at 1x, 2x and 3.1x text (decision 28):
// no overflow, the answers, tiles and Add a link whole and reachable, and
// never a word broken. With the longest content: a full note, links with
// long names, and a long one-word name for your match, which shrinks to
// fit rather than break (OneWordFits).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/event/santa_event_card.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';
import 'package:rounds/features/santa/models/wish_list.dart';
import 'package:rounds/features/santa/screen/santa_screen.dart';

import '../../../support/app_harness.dart';
import '../../../support/reachable.dart';
import '../../../support/real_font.dart';
import '../../event/event_test_kit.dart' show onEvent, openEvent;
import 'santa_screen_kit.dart';

const longNote =
    'Wool socks, a new card game, or anything for the grill. Dark roast '
    'coffee beans would be lovely too, and I never say no to hot sauce.';

const longLinks = WishList(
  note: longNote,
  links: [
    WishLink(
      url: 'https://www.example.com/shop/grill-set-3-piece',
      name: 'The three piece stainless grill set',
    ),
    WishLink(url: 'https://shop.example.org/coffee'),
    WishLink(url: 'https://example.net/socks', name: 'Socks'),
  ],
);

/// A first name with no space in it, as long as a name gets.
const longOneWordName = 'Bartholomew';

/// Steps frames: the match card wiggles and never settles.
Future<void> step(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final at = 'on the ${phone.name} at ${scale}x text';

      testWidgets('signed up, with a long wish list, holds $at', (
        tester,
      ) async {
        final world = SantaWorld(jordan)
          ..santa.budgetCents = 30000
          ..answers({jordan: SantaAnswer.joined, alex: SantaAnswer.joined})
          ..santa.wishes[jordan.id] = longLinks;
        await world.pump(tester, phone: phone, textScale: scale);
        await world.open(tester);
        expect(tester.takeException(), isNull);
        for (final words in [
          strings.santaInSoFar(2),
          strings.santaAddLinkTile,
          'The three piece stainless grill set',
          strings.santaWishFootnote,
        ]) {
          await expectReachable(tester, onSanta(find.text(words)));
        }
        expectNoBrokenWords(tester, within: find.byType(SantaScreen));
      });

      testWidgets('your revealed match with a long one-word name holds $at', (
        tester,
      ) async {
        final world = SantaWorld(jordan)
          ..answers({jordan: SantaAnswer.joined, alex: SantaAnswer.joined})
          ..drawn()
          ..santa.matches[jordan.id] = 'gone'
          ..santa.names['gone'] = longOneWordName
          ..santa.wishes['gone'] = longLinks;
        await world.pump(tester, phone: phone, textScale: scale);
        await world.open(tester, settle: false);
        await step(tester);
        final reveal = onSanta(find.text(strings.santaMatchTapToReveal));
        await tester.ensureVisible(reveal);
        await step(tester);
        await tester.tap(reveal);
        await step(tester);
        expect(tester.takeException(), isNull);
        await expectReachable(
          tester,
          onSanta(find.text(longOneWordName)),
          tappable: false,
        );
        await expectReachable(
          tester,
          onSanta(find.text(strings.santaWishRowNote)),
        );
        // "BARTHOLOMEW’S" in `overline` capitals is wider than the whole
        // column at 3.1x on the small phone: the heading shrinks, whole,
        // until it fits, as the name in the card does (OneWordFits).
        expectNoBrokenWords(tester, within: find.byType(SantaScreen));
      });

      // The card shows once you're in, and to the host before they are
      // (Sprint 16.6, decision 9): both chips.
      for (final host in [false, true]) {
        final who = host
            ? 'for the host before they\'re in'
            : 'once you\'re in';
        testWidgets('the card on the event page holds $at, $who', (
          tester,
        ) async {
          final world = SantaWorld(host ? sam : jordan)
            ..santa.budgetCents = 30000;
          if (!host) world.answers({jordan: SantaAnswer.joined});
          await world.pump(tester, phone: phone, textScale: scale);
          await openEvent(tester, world.eventId);
          expect(tester.takeException(), isNull);
          final card = onEvent(find.byType(SantaEventCard));
          await expectReachable(tester, card);
          expectNoBrokenWords(tester, within: card);
        });
      }
    }
  }
}
