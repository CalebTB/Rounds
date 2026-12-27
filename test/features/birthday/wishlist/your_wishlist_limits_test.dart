// limits-1, Part C: your wishlist at its limit and past it (V2WishMany,
// V2WishManyOpen, V2WishLapsed; Motion 75 · A longer wishlist). Builds 4
// and 5, Done when 2, 4 and 5, on fakes.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/button/fold_line.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/birthday/wishlist/data/wishlist_repository.dart';

import '../../../support/fake_birthday_repository.dart';
import '../../../support/fake_group_limits_repository.dart';
import 'wishlist_kit.dart';
import 'your_wishlist_test.dart' show fillSheet;

const group = BdayPeople.theUsuals;

/// The names on the tiles, in the order they are laid out.
List<String?> tileNames(WidgetTester tester) => [
  for (final tile in tester.widgetList<AppLinkTile>(find.byType(AppLinkTile)))
    tile.name,
];

/// Brings [what] into view and taps it. In a test's font "example.com"
/// is wider than half a phone, so the tiles take a row each and a long
/// list runs off the screen.
Future<void> tapInView(WidgetTester tester, FinderBase<Element> what) async {
  await tester.ensureVisible(what);
  await tester.pumpAndSettle();
  await tester.tap(what);
}

double gridHeight(WidgetTester tester) =>
    tester.getSize(find.byType(AppTileGrid)).height;

/// A group whose Rounds+ ended: the free numbers again.
final lapsed = fakeLapsedGroupLimits(
  lockedBefore: DateTime.utc(2025, 12),
  clearsAt: DateTime.utc(2027, 1, 14),
);

void main() {
  testWidgets('a free group at ten links: Add a link just goes, nothing '
      'folds and nothing says Rounds+', (tester) async {
    await pumpYourWishlist(
      tester,
      wishlists: manyWishesFake(count: 10, maxCount: 10),
      groupLimits: FakeGroupLimitsRepository(),
      groupId: group,
    );

    expect(find.byType(AppLinkTile), findsNWidgets(10));
    expect(find.text('Add a link'), findsNothing);
    expect(find.byType(FoldLine), findsNothing);
    expect(find.textContaining('Rounds+'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Rounds\\+')), findsNothing);
  });

  testWidgets('with Rounds+ the list takes 30: at ten, Add a link is still '
      'there and nothing folds', (tester) async {
    await pumpYourWishlist(
      tester,
      wishlists: manyWishesFake(count: 10),
      groupLimits: FakeGroupLimitsRepository(limits: fakePlusGroupLimits),
      groupId: group,
    );

    expect(find.byType(AppLinkTile), findsNWidgets(10));
    expect(find.text('Add a link'), findsOneWidget);
    expect(find.byType(FoldLine), findsNothing);
  });

  testWidgets('22 links show the first nine and Add a link, and "Show all '
      '22 links" opens the rest in place with Add a link at their end; '
      'Show fewer folds them away', (tester) async {
    await pumpYourWishlist(
      tester,
      wishlists: manyWishesFake(),
      groupLimits: FakeGroupLimitsRepository(limits: fakePlusGroupLimits),
      groupId: group,
    );

    // As many tiles as a free list has.
    expect(tileNames(tester), manyWishNames.sublist(0, 9));
    expect(find.text('Add a link'), findsOneWidget);
    expect(find.text('Show all 22 links'), findsOneWidget);
    final folded = gridHeight(tester);

    await tester.ensureVisible(find.text('Show all 22 links'));
    await tester.pumpAndSettle();
    final first = tester.getRect(find.text('Wool socks'));
    await tester.tap(find.text('Show all 22 links'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 60));
    // Part way: the list has grown some of the way down.
    final partWay = tester.getSize(find.byType(AnimatedSize)).height;
    expect(partWay, greaterThan(folded));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byType(AnimatedSize)).height,
      greaterThan(partWay),
    );

    expect(tileNames(tester), manyWishNames);
    expect(find.text('Show fewer'), findsOneWidget);
    expect(find.text('Show all 22 links'), findsNothing);
    // The first row stays where it is, open or folded.
    expect(tester.getRect(find.text('Wool socks')), first);
    // Add a link is the twenty-third tile, at the end.
    final addOpen = tester.getTopLeft(find.byType(AppAddTile));
    expect(
      addOpen.dy,
      greaterThan(tester.getTopLeft(find.byType(AppLinkTile).last).dy),
    );
    expect(find.text('Add a link'), findsOneWidget);

    await tapInView(tester, find.text('Show fewer'));
    await tester.pumpAndSettle();
    expect(tileNames(tester), manyWishNames.sublist(0, 9));
    expect(gridHeight(tester), folded);
    expect(find.text('Show all 22 links'), findsOneWidget);
  });

  testWidgets('the links Show all opens fade in', (tester) async {
    await pumpYourWishlist(
      tester,
      wishlists: manyWishesFake(),
      groupLimits: FakeGroupLimitsRepository(limits: fakePlusGroupLimits),
      groupId: group,
    );
    double shows(String name) => tester
        .widget<Opacity>(
          find
              .ancestor(of: find.text(name), matching: find.byType(Opacity))
              .first,
        )
        .opacity;

    await tapInView(tester, find.text('Show all 22 links'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(shows('Board game'), inExclusiveRange(0, 1));
    expect(shows('Wool socks'), 1);
    await tester.pumpAndSettle();
    expect(shows('Board game'), 1);
  });

  testWidgets('a link added while the list is folded keeps it folded, and '
      'Show all counts it', (tester) async {
    final wishes = manyWishesFake();
    await pumpYourWishlist(
      tester,
      wishlists: wishes,
      groupLimits: FakeGroupLimitsRepository(limits: fakePlusGroupLimits),
      groupId: group,
    );

    await tapInView(tester, find.text('Add a link'));
    await tester.pumpAndSettle();
    await fillSheet(tester, link: 'example.com/kettle', name: 'Kettle');
    await tester.tap(find.text('Add link'));
    await tester.pumpAndSettle();

    expect(wishes.lists[BdayPeople.caleb], hasLength(23));
    expect(tileNames(tester), manyWishNames.sublist(0, 9));
    expect(find.text('Show all 23 links'), findsOneWidget);

    await tapInView(tester, find.text('Show all 23 links'));
    await tester.pumpAndSettle();
    expect(tileNames(tester).last, 'Kettle');
  });

  testWidgets('the eleventh link folds the list', (tester) async {
    final wishes = manyWishesFake(count: 10);
    await pumpYourWishlist(
      tester,
      wishlists: wishes,
      groupLimits: FakeGroupLimitsRepository(limits: fakePlusGroupLimits),
      groupId: group,
    );

    await tapInView(tester, find.text('Add a link'));
    await tester.pumpAndSettle();
    await fillSheet(
      tester,
      link: 'example.com/rain-jacket',
      name: 'Rain jacket',
    );
    await tester.tap(find.text('Add link'));
    await tester.pumpAndSettle();

    expect(tileNames(tester), manyWishNames.sublist(0, 9));
    expect(find.text('Add a link'), findsOneWidget);
    expect(find.text('Show all 11 links'), findsOneWidget);
  });

  testWidgets('when Rounds+ ends every link is kept and Add a link is '
      'gone until the list is under ten; nothing says why', (tester) async {
    final wishes = manyWishesFake(maxCount: 10);
    await pumpYourWishlist(
      tester,
      wishlists: wishes,
      groupLimits: FakeGroupLimitsRepository(limits: lapsed),
      groupId: group,
    );

    // The first ten, with no Add a link among them.
    expect(tileNames(tester), manyWishNames.sublist(0, 10));
    expect(find.text('Add a link'), findsNothing);
    expect(find.text('Show all 22 links'), findsOneWidget);
    expect(find.textContaining('Rounds+'), findsNothing);

    await tapInView(tester, find.text('Show all 22 links'));
    await tester.pumpAndSettle();
    expect(tileNames(tester), manyWishNames);
    expect(find.text('Add a link'), findsNothing);
    expect(find.textContaining('Rounds+'), findsNothing);
    expect(wishes.lists[BdayPeople.caleb], hasLength(22));
  });

  testWidgets('a lapsed list under ten gets Add a link back', (tester) async {
    await pumpYourWishlist(
      tester,
      wishlists: manyWishesFake(count: 9, maxCount: 10),
      groupLimits: FakeGroupLimitsRepository(limits: lapsed),
      groupId: group,
    );
    expect(find.byType(AppLinkTile), findsNWidgets(9));
    expect(find.text('Add a link'), findsOneWidget);
    expect(find.byType(FoldLine), findsNothing);
  });

  testWidgets('at 30 links with Rounds+ Add a link goes, folded and open', (
    tester,
  ) async {
    final wishes = manyWishesFake()
      ..lists[BdayPeople.caleb]!.addAll([
        for (var i = 23; i <= 30; i++)
          Wish(id: 'more-$i', url: 'https://example.com/$i', name: 'Thing $i'),
      ]);
    await pumpYourWishlist(
      tester,
      wishlists: wishes,
      groupLimits: FakeGroupLimitsRepository(limits: fakePlusGroupLimits),
      groupId: group,
    );

    expect(find.byType(AppLinkTile), findsNWidgets(10));
    expect(find.text('Add a link'), findsNothing);
    await tapInView(tester, find.text('Show all 30 links'));
    await tester.pumpAndSettle();
    expect(find.byType(AppLinkTile), findsNWidgets(30));
    expect(find.text('Add a link'), findsNothing);
  });

  testWidgets('the limit rises when the group gets Rounds+ and goes back '
      'when it ends, with the list on screen', (tester) async {
    final limits = FakeGroupLimitsRepository();
    await pumpYourWishlist(
      tester,
      wishlists: manyWishesFake(count: 10),
      groupLimits: limits,
      groupId: group,
    );
    expect(find.text('Add a link'), findsNothing);

    limits.change(group, fakePlusGroupLimits);
    await tester.pumpAndSettle();
    expect(find.text('Add a link'), findsOneWidget);

    limits.change(group, lapsed);
    await tester.pumpAndSettle();
    expect(find.text('Add a link'), findsNothing);
    expect(find.byType(AppLinkTile), findsNWidgets(10));
  });

  testWidgets('someone in no group has the free list', (tester) async {
    await pumpYourWishlist(
      tester,
      wishlists: manyWishesFake(count: 10, maxCount: 10),
    );
    expect(find.byType(AppLinkTile), findsNWidgets(10));
    expect(find.text('Add a link'), findsNothing);
  });

  testWidgets('with Reduce Motion on the list is open at once and nothing '
      'slides', (tester) async {
    await pumpYourWishlist(
      tester,
      wishlists: manyWishesFake(),
      groupLimits: FakeGroupLimitsRepository(limits: fakePlusGroupLimits),
      groupId: group,
      reduceMotion: true,
    );
    final folded = tester.getSize(find.byType(AnimatedSize)).height;

    await tapInView(tester, find.text('Show all 22 links'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final open = tester.getSize(find.byType(AnimatedSize)).height;
    expect(open, greaterThan(folded));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AnimatedSize)).height, open);
    expect(tileNames(tester), manyWishNames);
  });

  testWidgets('at the largest text on a small phone a long list, folded '
      'and open, cuts nothing off', (tester) async {
    await pumpYourWishlist(
      tester,
      wishlists: manyWishesFake(),
      groupLimits: FakeGroupLimitsRepository(limits: fakePlusGroupLimits),
      groupId: group,
      width: 320,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byType(FoldLine));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FoldLine));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tileNames(tester), manyWishNames);
  });
}
