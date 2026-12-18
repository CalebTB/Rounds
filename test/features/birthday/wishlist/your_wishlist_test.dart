// bday-2, Part B: your wishlist on your profile (V2BdayWishMine). Done
// when 1 (add, change and remove a link; the eleventh is refused) and 5
// (your list looks the same whatever friends have claimed), on fakes.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/birthday/wishlist/data/wishlist_repository.dart';
import 'package:rounds/features/birthday/wishlist/yours/wish_link_sheet.dart';

import '../../../support/fake_birthday_repository.dart';
import '../../../support/fake_wishlist_repository.dart';
import 'wishlist_kit.dart';

/// Ten links on Caleb's list: as many as `wish_links_max_count` takes.
List<Wish> tenWishes() => [
  for (var i = 1; i <= 10; i++)
    Wish(id: 'full-$i', url: 'https://example.com/$i', name: 'Thing $i'),
];

Future<void> fillSheet(
  WidgetTester tester, {
  required String link,
  String? name,
}) async {
  final fields = find.descendant(
    of: find.byType(WishLinkSheet),
    matching: find.byType(EditableText),
  );
  await tester.enterText(fields.at(0), link);
  if (name != null) await tester.enterText(fields.at(1), name);
  await tester.pump();
}

void main() {
  testWidgets('shows your wishlist as V2BdayWishMine draws it', (tester) async {
    await pumpYourWishlist(tester, wishlists: boardsFake());

    expect(find.text('YOUR WISHLIST'), findsOneWidget);
    expect(find.byType(AppLinkTile), findsNWidgets(3));
    for (final name in ['Wool socks', 'Card game', 'Grill set']) {
      expect(find.text(name), findsOneWidget);
      expect(find.bySemanticsLabel('Remove $name'), findsOneWidget);
    }
    expect(find.text('Add a link'), findsOneWidget);
    expect(
      find.text(
        'Friends can claim one before your birthday. You never see who '
        'claimed what.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Add a link adds a tile at the end once it saved', (
    tester,
  ) async {
    final wishes = boardsFake();
    await pumpYourWishlist(tester, wishlists: wishes);

    await tester.tap(find.text('Add a link'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Copy it from the store’s page. Friends tap the tile to open '
        'it.',
      ),
      findsOneWidget,
    );
    await fillSheet(tester, link: 'example.com/kettle', name: 'Kettle');
    await tester.tap(find.text('Add link'));
    await tester.pumpAndSettle();

    expect(wishes.writes, ['add']);
    expect(
      wishes.lists[BdayPeople.caleb]!.last.url,
      'https://example.com/kettle',
    );
    expect(find.text('Kettle'), findsOneWidget);
    expect(find.byType(AppLinkTile), findsNWidgets(4));
  });

  testWidgets('the sheet says what is wrong with a link, and keeps it out', (
    tester,
  ) async {
    final wishes = boardsFake();
    await pumpYourWishlist(tester, wishlists: wishes);

    await tester.tap(find.text('Add a link'));
    await tester.pumpAndSettle();
    await fillSheet(tester, link: 'not a link');
    await tester.tap(find.text('Add link'));
    await tester.pumpAndSettle();
    expect(
      find.text('That isn’t a web link. Copy it from the store’s page.'),
      findsOneWidget,
    );

    await fillSheet(tester, link: 'https://example.com/wool-socks');
    await tester.tap(find.text('Add link'));
    await tester.pumpAndSettle();
    expect(find.text('That link is already on your list.'), findsOneWidget);
    expect(wishes.writes, isEmpty);
  });

  testWidgets('a tap on a tile changes its link and name', (tester) async {
    final wishes = boardsFake();
    await pumpYourWishlist(tester, wishlists: wishes);

    await tester.tap(find.text('Grill set'));
    await tester.pumpAndSettle();
    expect(find.text('Change this link'), findsOneWidget);
    expect(find.text('https://example.com/grill-set'), findsOneWidget);
    await fillSheet(
      tester,
      link: 'https://example.com/grill-tongs',
      name: 'Grill tongs',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(wishes.writes, ['change']);
    expect(find.text('Grill tongs'), findsOneWidget);
    expect(find.text('Grill set'), findsNothing);
  });

  testWidgets('the cross removes a link at once', (tester) async {
    final wishes = boardsFake();
    await pumpYourWishlist(tester, wishlists: wishes);

    await tester.tap(find.bySemanticsLabel('Remove Card game'));
    await tester.pumpAndSettle();

    expect(wishes.writes, ['remove']);
    expect(find.text('Card game'), findsNothing);
    expect(find.byType(AppLinkTile), findsNWidgets(2));
  });

  testWidgets('a removal that didn’t save puts the link back, with Retry', (
    tester,
  ) async {
    final wishes = boardsFake()
      ..failure = const WishlistFailure(WishlistProblem.unreachable);
    await pumpYourWishlist(tester, wishlists: wishes);

    await tester.tap(find.bySemanticsLabel('Remove Card game'));
    await tester.pumpAndSettle();

    expect(find.text('Card game'), findsOneWidget);
    expect(find.text('Couldn’t save your wishlist.'), findsOneWidget);
    wishes.failure = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Card game'), findsNothing);
  });

  testWidgets('with ten links Add a link goes, and an eleventh the server '
      'refuses says so', (tester) async {
    final wishes = boardsFake();
    wishes.lists[BdayPeople.caleb] = tenWishes();
    await pumpYourWishlist(tester, wishlists: wishes);
    expect(find.text('Add a link'), findsNothing);

    // Nine on the phone's last read; the tenth came from another phone.
    wishes.lists[BdayPeople.caleb] = tenWishes().sublist(0, 9);
    await tester.tap(find.bySemanticsLabel('Remove Thing 10'));
    await tester.pumpAndSettle();
    wishes.lists[BdayPeople.caleb]!.add(tenWishes().last);
    await tester.tap(find.text('Add a link'));
    await tester.pumpAndSettle();
    await fillSheet(tester, link: 'https://example.com/eleven');
    await tester.tap(find.text('Add link'));
    await showToast(tester);

    expect(wishes.lists[BdayPeople.caleb], hasLength(10));
    expect(find.text('That link can’t go on your wishlist.'), findsOneWidget);
  });

  testWidgets('looks the same whatever friends have claimed', (tester) async {
    final wishes = boardsFake();
    // Two friends' claims on Caleb's own list, in a plan he can't read.
    wishes.planPeople['calebs-plan'] = BdayPeople.caleb;
    wishes.claims[('calebs-plan', BdayWishes.woolSocks)] = BdayPeople.priya;
    wishes.claims[('calebs-plan', BdayWishes.grillSet)] = BdayPeople.dana;
    await pumpYourWishlist(tester, wishlists: wishes);

    expect(find.byType(AppLinkTile), findsNWidgets(3));
    expect(find.text('Taken'), findsNothing);
    expect(find.text('You’re getting this'), findsNothing);
    expect(find.textContaining('Priya'), findsNothing);
    expect(find.textContaining('Dana'), findsNothing);
  });

  testWidgets('an empty list offers Add a link', (tester) async {
    await pumpYourWishlist(tester, wishlists: FakeWishlistRepository());

    expect(find.text('YOUR WISHLIST'), findsOneWidget);
    expect(find.byType(AppLinkTile), findsNothing);
    expect(find.text('Add a link'), findsOneWidget);
  });

  testWidgets('a read that fails says so, with Try again', (tester) async {
    final wishes = boardsFake()
      ..readFailure = const WishlistFailure(WishlistProblem.unreachable);
    await pumpYourWishlist(tester, wishlists: wishes);

    expect(find.text('Couldn’t load your wishlist.'), findsOneWidget);
    wishes.readFailure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(AppLinkTile), findsNWidgets(3));
  });

  testWidgets('at the largest text on a small phone nothing is cut off', (
    tester,
  ) async {
    await pumpYourWishlist(
      tester,
      wishlists: boardsFake(),
      width: 320,
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
