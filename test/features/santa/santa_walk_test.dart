// Sprint 3's "Done when", walked through the real screens and the router on
// fakes, the seven test people each on a phone of their own
// (test/support/friend_phones.dart) on one fake server, and Sam on a
// second phone too:
//
//   - "An impossible set of pairs gives the host the message and writes
//     nothing." With three in and Sam and Jordan blocked, Draw names plays
//     the ring, then setup comes back saying to remove a pair, and the
//     server holds no match and no draw.
//   - "Signed in as each test person in turn, the host included, a read of
//     the pairs returns that person's own row and nothing else." On each
//     of the six phones in the draw, the match shown is that person's own,
//     never themselves or a blocked partner, and no one else's match or
//     wish list shows.
//   - "A wish list reads for its owner before the draw, and for its owner
//     and their Santa after it." After the reveal, each phone shows its
//     match's list and no third person's; a link tile opens the phone's
//     browser.
//   - "A second draw, a late "I'm in" and a draw by someone who isn't the
//     host are each refused." Sam's second phone, loaded before the draw,
//     draws again: refused, the pairs stay as drawn, and the screen moves
//     on. Taylor, whose event page loaded before the draw, says "I'm in"
//     under her RSVP after it: refused, and the question goes. Nobody but
//     Sam has Draw names.
//   - "The match hides again every time you leave the screen." On every
//     phone: revealed, then back to the event page and in again, hidden.
//     On Jordan's, to another tab and back too.
//
// The fake server draws as the real one does (draw_secret_santa): every
// pair or none, never yourself, never a blocked pair, and "impossible"
// when the pairs leave no way, from a seeded shuffle. The real server's
// draw, 200 times with two blocked pairs, is supabase/tests/
// draw_secret_santa_test.sql; its secrecy as each of the seven,
// secret_santa_secrecy_test.sql; the same requests through the real
// repository, test/local_stack/santa_flow_local_stack_test.dart.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/event/santa_event_card.dart';
import 'package:rounds/features/event/santa_question.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/santa/data/santa_failure.dart';
import 'package:rounds/features/santa/host/add_pair_sheet.dart';
import 'package:rounds/features/santa/host/santa_host_setup.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';
import 'package:rounds/features/santa/models/santa_pair.dart';
import 'package:rounds/features/santa/models/wish_list.dart';
import 'package:rounds/features/santa/screen/santa_screen.dart';
import 'package:rounds/features/santa/widgets/drawing_names.dart';
import 'package:rounds/features/santa/widgets/match_card.dart';

import '../../support/app_harness.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_santa_repository.dart';
import '../../support/fake_time_zone.dart';
import '../../support/friend_phones.dart';
import '../event/event_test_kit.dart' show onEvent, openEvent;

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final riley = testPeople[3];
final casey = testPeople[4];
final morgan = testPeople[5];
final taylor = testPeople[6];

const swapId = 'the-swap';
const swapTitle = 'Secret Santa swap';

/// The server, drawing names as `draw_secret_santa` does: the host only,
/// once, at least [minPeople] in, and every pair or none. A shuffle seeded
/// with [seed] and the draw's number picks among the ways the pairs allow.
class DrawingSantaServer extends FakeSantaRepository {
  DrawingSantaServer({
    required super.caller,
    required super.eventId,
    required super.groupId,
    required super.hostId,
    required super.members,
    required this.seed,
  });

  final int seed;

  @override
  Future<void> draw(String eventId) async {
    draws++;
    if (eventId != this.eventId || caller() != hostId) {
      throw const SantaFailure(SantaProblem.notFound);
    }
    if (!on) throw const SantaFailure(SantaProblem.off);
    if (drawnAt != null) throw const SantaFailure(SantaProblem.alreadyDrawn);
    final joined = [
      for (final entry in answers.entries)
        if (entry.value == SantaAnswer.joined && members.contains(entry.key))
          entry.key,
    ];
    if (joined.length < minPeople) {
      throw const SantaFailure(SantaProblem.tooFew);
    }
    final drawn = _search(joined, {}, Random(seed + draws));
    if (drawn == null) throw const SantaFailure(SantaProblem.impossible);
    this.matches.addAll(drawn);
    drawnAt = DateTime.utc(2026, 12, 10, 20);
  }

  /// Every giver after those in [sofar] given someone left, or null when
  /// no way is left.
  Map<String, String>? _search(
    List<String> givers,
    Map<String, String> sofar,
    Random random,
  ) {
    if (sofar.length == givers.length) return sofar;
    final giver = givers[sofar.length];
    final taken = sofar.values.toSet();
    final choices = [
      for (final receiver in givers)
        if (receiver != giver &&
            !taken.contains(receiver) &&
            !pairs.contains(SantaPair(giver, receiver)))
          receiver,
    ]..shuffle(random);
    for (final receiver in choices) {
      final found = _search(givers, {...sofar, giver: receiver}, random);
      if (found != null) return found;
    }
    return null;
  }
}

/// Each person's wish list, as they wrote it on their own phone: a note
/// and one link tile.
WishList wishOf(TestPerson person) => WishList(
  note: '${person.firstName} hopes for warm socks',
  links: [
    WishLink(
      url: 'https://example.com/${person.firstName.toLowerCase()}',
      name: '${person.firstName}’s pick',
    ),
  ],
);

/// Lets a while of frames run, for a screen whose hidden match card
/// wiggles and never settles.
Future<void> step(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Finder onSanta(Finder finder) =>
    find.descendant(of: find.byType(SantaScreen), matching: finder);

Finder get santaCard => onEvent(find.byType(SantaEventCard));

/// Opens the swap's event page in Events, as its card does, then its
/// Secret Santa from the card on the page.
Future<void> openSwapSanta(WidgetTester tester, {bool settle = true}) async {
  await openEvent(tester, swapId);
  await tapSantaCard(tester, settle: settle);
}

Future<void> tapSantaCard(WidgetTester tester, {bool settle = true}) async {
  await shown(tester, santaCard);
  await tester.tap(santaCard);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await step(tester);
  }
  expect(find.byType(SantaScreen), findsOneWidget);
}

/// Scrolls [finder] into view, and draws the frame that shows it there.
Future<void> shown(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
}

/// On the swap's event page: answers the RSVP Going, so "Join Secret
/// Santa?" shows under it, and says I'm in there unless [join] is false
/// (Sprint 16.6, decision 8).
Future<void> answerOnEvent(WidgetTester tester, {bool join = true}) async {
  final going = find.descendant(
    of: onEvent(find.byType(AppChoice<RsvpResponse>)),
    matching: find.text(strings.eventRsvpGoing),
  );
  await shown(tester, going);
  await tester.tap(going);
  await tester.pumpAndSettle();
  if (join) await sayImIn(tester);
}

/// Taps I'm in under the event page's RSVP, and lets it settle unless
/// [settle] is false.
Future<void> sayImIn(WidgetTester tester, {bool settle = true}) async {
  final option = find.descendant(
    of: onEvent(find.byType(SantaQuestion)),
    matching: find.text(strings.eventSantaQuestionIn),
  );
  await shown(tester, option);
  await tester.tap(option);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await step(tester);
  }
}

/// Pulls the Secret Santa screen down from its top far enough to read it
/// again: the screen is first scrolled back to the top.
Future<void> pullDownSanta(WidgetTester tester, {bool settle = true}) async {
  final list = onSanta(find.byType(Scrollable)).first;
  final position = tester.state<ScrollableState>(list).position;
  position.jumpTo(position.minScrollExtent);
  await tester.pump();
  await tester.fling(
    onSanta(find.byType(Scrollable)).first,
    const Offset(0, 500),
    1000,
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await step(tester);
  }
}

/// On the host's screen: Add a pair, the two picked by their tiles, and
/// Add this pair.
Future<void> addPair(WidgetTester tester, String first, String second) async {
  final add = onSanta(find.text(strings.santaHostAddPair));
  await shown(tester, add);
  await tester.tap(add);
  await tester.pumpAndSettle();
  for (final name in [first, second]) {
    await tester.tap(
      find.descendant(of: find.byType(PairPicker), matching: find.text(name)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
  await tester.tap(find.text(strings.santaHostAddThisPair));
  await tester.pumpAndSettle();
}

/// Draw names, asked and confirmed, and the ring played to its end.
Future<void> drawNames(WidgetTester tester) async {
  final button = onSanta(find.text(strings.santaHostDrawNames));
  await shown(tester, button);
  await tester.tap(button);
  await step(tester);
  expect(find.text(strings.santaHostDrawBody), findsOneWidget);
  await tester.tap(find.text(strings.santaHostDrawNames).last);
  await tester.pump();
  for (var i = 0; i < 250; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  await step(tester);
  expect(find.byType(DrawingNames), findsNothing);
}

/// The hidden match: the card to tap, and nobody's name or list behind it.
void expectHidden(WidgetTester tester) {
  expect(onSanta(find.byType(MatchCard)), findsOneWidget);
  expect(onSanta(find.text(strings.santaMatchTapToReveal)), findsOneWidget);
  expect(onSanta(find.text(strings.santaRevealToSee)), findsOneWidget);
  for (final person in testPeople) {
    expect(
      onSanta(
        find.text(strings.santaNamedWishList(person.firstName).toUpperCase()),
      ),
      findsNothing,
      reason: '${person.firstName}’s list shows behind the hidden card',
    );
    expect(
      onSanta(find.text(wishOf(person).links.single.name!)),
      findsNothing,
      reason: '${person.firstName}’s link tile shows behind the hidden card',
    );
  }
}

void main() {
  testWidgets('the seven test people sign up, Sam blocks two pairs and '
      'draws, and each phone reveals only its own match, hidden again on '
      'leaving', (tester) async {
    final server = FriendPhones(
      clock: FakeClock(
        FakeTimeZone.central.momentAt(
          const CalendarDay(2026, 12, 6),
          const ClockTime(12, 0),
        ),
      ),
    );
    server.events.addEvent(
      id: swapId,
      groupId: server.groupId,
      creatorId: sam.id,
      title: swapTitle,
      start: StartsAt(
        FakeTimeZone.central.momentAt(
          const CalendarDay(2026, 12, 19),
          const ClockTime(18, 0),
        ),
      ),
      secretSanta: true,
    );
    final santa = DrawingSantaServer(
      caller: server.caller,
      eventId: swapId,
      groupId: server.groupId,
      hostId: sam.id,
      members: [for (final person in testPeople) person.id],
      seed: 20261219,
    )..names.addAll({for (final p in testPeople) p.id: p.firstName});
    for (final person in testPeople) {
      santa.wishes[person.id] = wishOf(person);
    }
    server.santa = santa;

    FriendPhone phoneOf(TestPerson person) =>
        FriendPhone(person, FakeTimeZone.central);
    final sams = phoneOf(sam);
    final samsOther = phoneOf(sam);
    final phones = {
      for (final person in testPeople.skip(1)) person: phoneOf(person),
    };

    // Sam says he's in under his RSVP on the event page (Sprint 16.6,
    // decision 8), then opens the swap's Secret Santa from its card: his
    // setup.
    await server.restart(tester, sams);
    await openEvent(tester, swapId);
    await answerOnEvent(tester);
    expect(santa.answers[sam.id], SantaAnswer.joined);
    await tapSantaCard(tester);
    expect(onSanta(find.byType(SantaHostSetup)), findsOneWidget);

    // Jordan and Alex say they're in. Neither has setup or Draw names.
    for (final person in [jordan, alex]) {
      await server.restart(tester, phones[person]!);
      await openEvent(tester, swapId);
      await answerOnEvent(tester);
      expect(santa.answers[person.id], SantaAnswer.joined);
      await tapSantaCard(tester);
      expect(find.byType(SantaHostSetup), findsNothing);
      expect(onSanta(find.text(strings.santaHostDrawNames)), findsNothing);
    }

    // Three in, and Sam blocks himself and Jordan: no draw exists. The
    // ring plays, setup comes back with the message, and nothing is
    // written.
    await server.show(tester, sams);
    await pullDownSanta(tester);
    await addPair(tester, strings.santaHostYou, jordan.firstName);
    expect(santa.pairs, {SantaPair(sam.id, jordan.id)});
    await drawNames(tester);
    await tester.pumpAndSettle();
    expect(santa.draws, 1);
    expect(
      onSanta(find.text(strings.santaHostPairsImpossible)),
      findsOneWidget,
    );
    expect(onSanta(find.byType(SantaHostSetup)), findsOneWidget);
    expect(onSanta(find.byType(MatchCard)), findsNothing);
    expect(santa.drawnAt, isNull);
    expect(santa.matches, isEmpty);
    expect(santa.pairs, {SantaPair(sam.id, jordan.id)});

    // Riley, Casey and Morgan say they're in. Taylor says she's going and
    // leaves "Join Secret Santa?" unanswered: no card for her yet.
    for (final person in [riley, casey, morgan]) {
      await server.restart(tester, phones[person]!);
      await openEvent(tester, swapId);
      await answerOnEvent(tester);
      await tapSantaCard(tester);
      expect(onSanta(find.text(strings.santaHostDrawNames)), findsNothing);
    }
    await server.restart(tester, phones[taylor]!);
    await openEvent(tester, swapId);
    await answerOnEvent(tester, join: false);
    expect(onEvent(find.byType(SantaQuestion)), findsOneWidget);
    expect(santaCard, findsNothing);
    expect(santa.answers.containsKey(taylor.id), isFalse);

    // Sam's other phone opens setup too, before the draw.
    await server.restart(tester, samsOther);
    await openSwapSanta(tester);
    expect(onSanta(find.byType(SantaHostSetup)), findsOneWidget);

    // Sam pulls down, blocks Alex and Riley as well, and draws.
    await server.show(tester, sams);
    await pullDownSanta(tester);
    await addPair(tester, alex.firstName, riley.firstName);
    expect(santa.pairs, {
      SantaPair(sam.id, jordan.id),
      SantaPair(alex.id, riley.id),
    });
    // Draw names can be tapped again. (The message from the last draw
    // stays while its pairs are all still there, even with three more in:
    // santa_host_setup.dart's stillImpossible looks at the pairs alone.)
    expect(
      tester
          .widget<AppButton>(
            find.ancestor(
              of: onSanta(find.text(strings.santaHostDrawNames)),
              matching: find.byType(AppButton),
            ),
          )
          .onPressed,
      isNotNull,
    );
    await drawNames(tester);
    expect(santa.draws, 2);
    expect(santa.drawnAt, isNotNull);
    expect(onSanta(find.byType(SantaHostSetup)), findsNothing);

    final drawnIn = [sam, jordan, alex, riley, casey, morgan];
    expect(santa.matches.keys.toSet(), {for (final p in drawnIn) p.id});
    expect(santa.matches.values.toSet(), {for (final p in drawnIn) p.id});
    for (final entry in santa.matches.entries) {
      expect(entry.value, isNot(entry.key));
      expect(santa.pairs.contains(SantaPair(entry.key, entry.value)), isFalse);
    }
    final asDrawn = Map.of(santa.matches);
    final nameOf = {for (final p in testPeople) p.id: p};

    // Each of the six: the match card hidden, then revealed as their own
    // match with that person's wish list and nobody else's; and hidden
    // again after going back to the event page and in again.
    for (final person in drawnIn) {
      final phone = person == sam ? sams : phones[person]!;
      await server.show(tester, phone, settle: false);
      if (person != sam) await pullDownSanta(tester, settle: false);
      expectHidden(tester);

      await tester.tap(onSanta(find.text(strings.santaMatchTapToReveal)));
      await step(tester);
      final match = nameOf[santa.matches[person.id]]!;
      expect(match, isNot(person));
      expect(onSanta(find.text(match.firstName)), findsOneWidget);
      expect(
        onSanta(
          find.text(strings.santaNamedWishList(match.firstName).toUpperCase()),
        ),
        findsOneWidget,
      );
      expect(onSanta(find.text(wishOf(match).note!)), findsOneWidget);
      expect(
        onSanta(find.text(wishOf(match).links.single.name!)),
        findsOneWidget,
      );
      for (final other in testPeople) {
        if (other == match || other == person) continue;
        expect(
          onSanta(find.text(wishOf(other).note!)),
          findsNothing,
          reason: '${person.firstName} sees ${other.firstName}’s note',
        );
        expect(
          onSanta(find.text(wishOf(other).links.single.name!)),
          findsNothing,
          reason: '${person.firstName} sees ${other.firstName}’s link',
        );
      }

      // Leave by going back, and come in again from the card.
      await tester.tap(onSanta(find.byType(TopBarBack)));
      await step(tester);
      expect(find.byType(SantaScreen), findsNothing);
      expect(find.byType(EventScreen), findsOneWidget);
      await tapSantaCard(tester, settle: false);
      expectHidden(tester);
    }

    // Jordan reveals again, opens his match's link tile in the browser,
    // then goes to Home and back: hidden again.
    await server.show(tester, phones[jordan]!, settle: false);
    await tester.tap(onSanta(find.text(strings.santaMatchTapToReveal)));
    await step(tester);
    final jordansMatch = nameOf[santa.matches[jordan.id]]!;
    final tile = onSanta(find.text(wishOf(jordansMatch).links.single.name!));
    await shown(tester, tile);
    await tester.tap(tile);
    await step(tester);
    expect(server.links.opened, [wishOf(jordansMatch).links.single.uri]);
    await tester.tap(tabBarLabel(strings.tabHome));
    await step(tester);
    await tester.tap(tabBarLabel(strings.tabEvents));
    await step(tester);
    expectHidden(tester);

    // A late "I'm in": Taylor's event page loaded before the draw. The
    // server refuses it, and her page moves on: the question goes, and no
    // card comes.
    // Hidden match cards on the phones in the pocket still wiggle, so from
    // here on the screen never settles.
    await server.show(tester, phones[taylor]!, settle: false);
    expect(onEvent(find.byType(SantaQuestion)), findsOneWidget);
    await sayImIn(tester, settle: false);
    expect(santa.answers.containsKey(taylor.id), isFalse);
    expect(santa.matches.containsKey(taylor.id), isFalse);
    expect(onEvent(find.byType(SantaQuestion)), findsNothing);
    expect(santaCard, findsNothing);

    // A second draw, from Sam's other phone, whose setup loaded before the
    // first: refused, nothing redrawn, and the screen moves on to his
    // match, hidden.
    await server.show(tester, samsOther, settle: false);
    expect(onSanta(find.byType(SantaHostSetup)), findsOneWidget);
    await drawNames(tester);
    expect(santa.draws, 3);
    expect(santa.matches, asDrawn);
    expect(onSanta(find.byType(SantaHostSetup)), findsNothing);
    expectHidden(tester);
  });
}
