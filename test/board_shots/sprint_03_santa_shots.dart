// Sprint 3 · Secret Santa: its nine boards, each opened on the same fakes
// its screen tests use. The swap is Sam's, with a $30 limit, in The
// Usuals.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';
import 'package:rounds/features/santa/models/santa_pair.dart';
import 'package:rounds/features/santa/models/wish_list.dart';

import '../features/event/event_test_kit.dart' show openEvent;
import '../features/santa/screen/santa_screen_kit.dart';
import '../support/app_harness.dart';
import '../support/fake_event_photos.dart';
import 'board_shot.dart';

/// The swap as [me] sees it, with a $30 limit and [joined] in.
SantaWorld _swap(TestPerson me, List<TestPerson> joined) => SantaWorld(me)
  ..santa.budgetCents = 3000
  ..answers({for (final p in joined) p: SantaAnswer.joined});

/// Sam's swap with Sam, Jordan and Alex in, Jordan and Alex a pair, open
/// on the Secret Santa screen as its host.
Future<void> _hostSetup(WidgetTester tester) async {
  final world = _swap(sam, [sam, jordan, alex]);
  world.santa.pairs.add(SantaPair(jordan.id, alex.id));
  await world.pump(tester, eventPhotos: FakeEventPhotos.free());
  await world.open(tester);
}

/// Jordan in, with a note on the wish list, on the Secret Santa screen.
Future<SantaWorld> _signedUp(WidgetTester tester) async {
  final world = _swap(jordan, [sam, riley, jordan]);
  world.santa.wishes[jordan.id] = const WishList(note: 'Wool socks, size M');
  await world.pump(tester, eventPhotos: FakeEventPhotos.free());
  await world.open(tester);
  return world;
}

/// Names drawn for Jordan: Jordan, Sam and Alex in, Riley out. The match
/// card wiggles until revealed, so this steps frames instead of settling.
Future<void> _drawn(WidgetTester tester) async {
  final world = _swap(jordan, [jordan, sam, alex])
    ..answers({riley: SantaAnswer.notThisYear})
    ..drawn()
    ..santa.wishes[sam.id] = const WishList(
      note: 'Hot sauce sampler',
      links: [
        WishLink(url: 'https://example.org/sauce', name: 'Hot sauce set'),
      ],
    );
  await world.pump(tester, eventPhotos: FakeEventPhotos.free());
  await world.open(tester, settle: false);
  await _frames(tester);
}

/// Thirty frames, 1.5 seconds of the screen's motion.
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

final sprint03Shots = [
  BoardShot(
    board: 'MvpSantaEvent',
    dark: 'DarkSantaEvent',
    open: (tester) async {
      final world = _swap(alex, testPeople);
      await world.pump(tester, eventPhotos: FakeEventPhotos.free());
      await openEvent(tester, world.eventId);
    },
  ),
  BoardShot(
    board: 'MvpSanta',
    dark: 'DarkSanta',
    open: (tester) async {
      final world = _swap(jordan, [sam, riley, casey, morgan, taylor]);
      await world.pump(tester, eventPhotos: FakeEventPhotos.free());
      await world.open(tester);
    },
  ),
  BoardShot(board: 'MvpSantaIn', dark: 'DarkSantaIn', open: _signedUp),
  BoardShot(
    board: 'MvpSantaInEdit',
    dark: 'DarkSantaInEdit',
    open: (tester) async {
      await _signedUp(tester);
      await tester.tap(onSanta(find.text(strings.santaAddLinkTile)));
      await tester.pumpAndSettle();
      final link = find.widgetWithText(AppTextField, strings.santaLinkLabel);
      final name = find.widgetWithText(
        AppTextField,
        strings.santaLinkNameLabel,
      );
      await tester.enterText(
        find.descendant(of: link, matching: find.byType(EditableText)),
        'example.com/shop/grill-set',
      );
      await tester.enterText(
        find.descendant(of: name, matching: find.byType(EditableText)),
        'Grill set',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(board: 'MvpSantaMatch', dark: 'DarkSantaMatch', open: _drawn),
  BoardShot(
    board: 'MvpSantaRevealed',
    dark: 'DarkSantaRevealed',
    open: (tester) async {
      await _drawn(tester);
      await tester.tap(onSanta(find.text(strings.santaMatchTapToReveal)));
      await _frames(tester);
    },
  ),
  BoardShot(board: 'MvpSantaHost', dark: 'DarkSantaHost', open: _hostSetup),
  BoardShot(
    board: 'MvpSantaPair',
    dark: 'DarkSantaPair',
    open: (tester) async {
      await _hostSetup(tester);
      await tester.tap(find.text(strings.santaHostAddPair));
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'MvpSantaDraw',
    dark: 'DarkSantaDraw',
    open: (tester) async {
      await _hostSetup(tester);
      // Draw names sits under the tab bar until the screen is scrolled.
      await tester.ensureVisible(find.text(strings.santaHostDrawNames));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.santaHostDrawNames));
      await tester.pumpAndSettle();
      // The confirm sheet: its own Draw names under the screen's.
      expect(find.text(strings.santaHostDrawNames), findsNWidgets(2));
    },
  ),
];
