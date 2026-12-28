// Photos piece 2 · Part B · Making a collage: Bonfire night's 24 photos,
// picked in the boards' order and laid out three ways, as Alex does it.
// The pictures and the people are `photo_shot_kit.dart`'s. The laid ones
// carry the app's wordmark, so they are drawn with its display font.
import 'package:flutter_test/flutter_test.dart';

import '../features/photos/collage/collage_kit.dart' show next, pick;
import '../support/app_harness.dart';
import 'board_shot.dart';
import 'photo_shot_kit.dart';

/// The boards' four, in the order they were picked, and the two after.
const _four = ['p1', 'p4', 'p3', 'p2'];
const _six = [..._four, 'p5', 'p6'];

/// Bonfire night's Photos page.
Future<void> _start(WidgetTester tester) async {
  final shot = BonfireShot(photos: (id) => shotPhotos(id, 24));
  await shot.pump(tester);
  await openEventPhotos(tester, shot.id);
}

/// The collage's grid with [ids] picked.
Future<void> _picked(WidgetTester tester, List<String> ids) async {
  await _start(tester);
  await tester.tap(collageButton);
  await tester.pumpAndSettle();
  await pick(tester, ids);
}

/// The collage of [ids], in the layout named [layout] unless it is the one
/// it opens in. Its pictures are read outside the test's own clock.
Future<void> _laid(
  WidgetTester tester,
  List<String> ids, {
  String? layout,
}) async {
  await _picked(tester, ids);
  await next(tester);
  if (layout != null) {
    await tester.tap(find.text(layout));
    await tester.pumpAndSettle();
  }
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}

final photos2CollageShots = [
  BoardShot(board: 'V2CollageStart', dark: 'DarkV2CollageStart', open: _start),
  BoardShot(
    board: 'V2CollagePick',
    dark: 'DarkV2CollagePick',
    open: (tester) => _picked(tester, _four),
  ),
  BoardShot(
    board: 'V2CollagePickFull',
    dark: 'DarkV2CollagePickFull',
    open: (tester) => _picked(tester, _six),
  ),
  BoardShot(
    board: 'V2CollageGrid',
    dark: 'DarkV2CollageGrid',
    open: (tester) => _laid(tester, _four),
    displayFont: true,
  ),
  BoardShot(
    board: 'V2CollageBig',
    dark: 'DarkV2CollageBig',
    open: (tester) => _laid(tester, _four, layout: strings.collageLayoutBig),
    displayFont: true,
  ),
  BoardShot(
    board: 'V2CollagePrints',
    dark: 'DarkV2CollagePrints',
    open: (tester) => _laid(tester, _four, layout: strings.collageLayoutPrints),
    displayFont: true,
  ),
  BoardShot(
    board: 'V2CollageSix',
    dark: 'DarkV2CollageSix',
    open: (tester) => _laid(tester, _six),
    displayFont: true,
  ),
];
