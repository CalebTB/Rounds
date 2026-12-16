// The split offer on the host's Home (money-1, Part C; Done when 2 and
// 4): a card for each of the host's offers on the group Home shows, and
// its one-offs, latest first; Not this time closes it on the server and
// takes the card away; Split it opens Split the cost with who came.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/split/split_offer_card.dart';
import 'package:rounds/features/split/split_repository.dart';
import 'package:rounds/features/split/split_share_tile.dart';

import '../../board_shots/board_world.dart';
import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import 'split_kit.dart';

/// The eyebrow of the card for [title], when it was.
String eyebrow(String title, String when) =>
    strings.splitOfferWhen(title, when).toUpperCase();

void main() {
  setUpAll(loadRoboto);

  testWidgets('with no offer Home shows no card', (tester) async {
    await BoardWorld().pump(tester);
    expect(offerCards, findsNothing);
  });

  testWidgets('a card for each offer on this group and on one-offs, the '
      'latest first; none for another group\'s', (tester) async {
    final world = BoardWorld();
    world.splits
      ..put(offerOf(sam, groupId: world.groupId))
      ..put(
        offerOf(
          sam,
          eventId: 'book-club',
          title: 'Book club',
          endsAt: fridayEnds.subtract(const Duration(days: 1)),
        ),
      )
      ..put(
        offerOf(
          sam,
          eventId: 'work-drinks',
          title: 'Work drinks',
          groupId: 'another-group',
        ),
      );
    await world.pump(tester);

    expect(offerCards, findsNWidgets(2));
    final taco = find.text(eyebrow('Taco night', strings.splitOfferLastNight));
    final book = find.text(eyebrow('Book club', 'Thursday'));
    expect(taco, findsOneWidget);
    expect(book, findsOneWidget);
    expect(tester.getTopLeft(taco).dy, lessThan(tester.getTopLeft(book).dy));
    expect(find.textContaining('WORK DRINKS'), findsNothing);
    expect(find.text(strings.splitOfferMessage(8)), findsNWidgets(2));
  });

  testWidgets('it sits above Coming up', (tester) async {
    final world = BoardWorld();
    world.splits.put(offerOf(sam, groupId: world.groupId));
    await world.pump(tester);

    expect(
      tester.getBottomLeft(offerCards).dy,
      lessThan(tester.getTopLeft(find.text(strings.homeComingUp)).dy),
    );
  });

  testWidgets('Not this time closes the offer and the card goes', (
    tester,
  ) async {
    final world = BoardWorld();
    world.splits.put(offerOf(sam, groupId: world.groupId));
    await world.pump(tester);

    await tapShownSettled(tester, buttonOf(strings.splitOfferNotThisTime));

    expect(world.splits.closed, ['taco-night']);
    expect(offerCards, findsNothing);
  });

  testWidgets('Not this time that fails brings the card back and says so', (
    tester,
  ) async {
    final world = BoardWorld();
    world.splits.put(offerOf(sam, groupId: world.groupId));
    await world.pump(tester);
    world.splits.failure = MoneyFailureKind.offline;

    await tester.ensureVisible(buttonOf(strings.splitOfferNotThisTime));
    await tester.pumpAndSettle();
    await tester.tap(buttonOf(strings.splitOfferNotThisTime));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(offerCards, findsOneWidget);
    expect(find.text(strings.splitOfferCloseFailed), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('the card goes at once, before the server answers', (
    tester,
  ) async {
    final world = BoardWorld();
    world.splits.put(offerOf(sam, groupId: world.groupId));
    await world.pump(tester);
    final hold = world.splits.hold = Completer<void>();

    await tester.ensureVisible(buttonOf(strings.splitOfferNotThisTime));
    await tester.pumpAndSettle();
    await tester.tap(buttonOf(strings.splitOfferNotThisTime));
    await tester.pumpAndSettle();
    expect(offerCards, findsNothing);

    hold.complete();
    await tester.pumpAndSettle();
    expect(offerCards, findsNothing);
  });

  testWidgets('Split it opens Split the cost with everyone who came', (
    tester,
  ) async {
    final world = BoardWorld();
    world.splits.put(offerOf(sam, groupId: world.groupId));
    await world.pump(tester);

    await tapShownSettled(tester, buttonOf(strings.splitOfferSplit));

    expect(splitScreen, findsOneWidget);
    expect(find.text(strings.splitWhoCame(8).toUpperCase()), findsOneWidget);
    expect(find.byType(SplitShareTile), findsNWidgets(8));
    expect(shareTile(strings.splitYou), findsOneWidget);
    expect(shareTile('Robin'), findsOneWidget);
    expect(find.byType(SplitOfferCard), findsNothing);
  });
}
