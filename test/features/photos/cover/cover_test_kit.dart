// What the tests of an event's cover share (photos-2 Part C): an event with
// a cover, over or still to come, in a group with Rounds+ or without, and
// the ways to find the cover wherever it shows.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/toast/toast_view.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/photos/cover/cover_bar.dart';
import 'package:rounds/features/photos/cover/event_cover_frame.dart';
import 'package:rounds/features/photos/cover/event_cover_picture.dart';
import 'package:rounds/features/photos/cover/event_cover_top.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';
import 'package:rounds/features/photos/event/event_pages.dart';
import 'package:rounds/features/photos/event/event_pages_controller.dart';

import '../../../support/app_harness.dart';
import '../event/event_photos_kit.dart';

export '../event/event_photos_kit.dart';

/// [photosWorld] with [count] photos, `p1` on, newest first, and [cover]
/// the event's cover. Sam, the host, is signed in unless [me] says.
(EventWorld, String) coverWorld({
  TestPerson? me,
  PhotosPass pass = withPlus,
  bool upcoming = false,
  bool cancelled = false,
  int count = 3,
  String? cover = 'p2',
}) {
  final (world, id) = photosWorld(
    me: me ?? sam,
    pass: pass,
    upcoming: upcoming,
    cancelled: cancelled,
    photos: (id) => photosFrom(id, count, [alex, sam]),
  );
  if (cover != null) world.photos.cover(id, cover);
  return (world, id);
}

/// A free group's event: its cover is the only picture it has.
(EventWorld, String) freeCoverWorld({
  TestPerson? me,
  bool upcoming = true,
  bool covered = true,
}) => coverWorld(
  me: me,
  pass: neverPlus,
  upcoming: upcoming,
  count: covered ? 1 : 0,
  cover: covered ? 'p1' : null,
);

/// The picture at the top of the event.
Finder get coverTop => onEvent(find.byType(EventCoverTop));

/// How much of the cover's room is open at the top of the event, 0 to 1.
double coverOpen(WidgetTester tester) => coverPages(tester)?.coverOpen ?? 0;

/// What moves the event's top, or null for a plain event of one page.
EventPagesController? coverPages(WidgetTester tester) => tester
    .widget<EventCoverFrame>(onEvent(find.byType(EventCoverFrame)))
    .controller;

/// Whether the event shows a cover, all of it, under the bar over it.
void expectCovered(WidgetTester tester) {
  expect(coverOpen(tester), 1);
  expect(coverTop, findsOneWidget);
  final screen = tester.getRect(find.byType(EventScreen));
  final top = tester.getRect(coverTop);
  expect(top.topLeft, screen.topLeft);
  expect(top.width, screen.width);
  expect(
    top.height,
    coverPages(tester)!.coverHeight(
      EventPages.coverHeightOf(tester.element(find.byType(EventPages))),
    ),
  );
  expect(onEvent(find.byType(CoverBar)), findsOneWidget);
}

/// Whether the event has no cover: its plain bar, and no room for one.
void expectPlain(WidgetTester tester) {
  expect(coverOpen(tester), 0);
  expect(coverTop, findsNothing);
  expect(onEvent(find.byType(CoverBar)), findsNothing);
}

/// The covers drawn inside [box].
Finder coversIn(Finder box) =>
    find.descendant(of: box, matching: find.byType(EventCoverPicture));

/// The pictures a cover inside [box] is drawn from, bottom to top.
List<ImageProvider> layersIn(WidgetTester tester, Finder box) => tester
    .widget<CoverLayers>(
      find.descendant(of: box, matching: find.byType(CoverLayers)),
    )
    .layers;

/// More, over a cover or on the plain bar.
Finder get more =>
    find.bySemanticsLabel(strings.eventMoreOptions).hitTestable();

/// Opens the event's More menu and its [row].
Future<void> openFromMore(WidgetTester tester, String row) async {
  await tester.tap(more);
  await tester.pumpAndSettle();
  await tester.tap(find.text(row));
  await tester.pumpAndSettle();
}

/// Taps [finder] and lets what it starts run, short of a toast going away
/// by itself, which a settle waits for.
Future<void> tapFor(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await frames(tester, const Duration(milliseconds: 900));
}

/// A toast's words, wherever it shows.
Finder toastSaying(String words) =>
    find.descendant(of: find.byType(AppToastView), matching: find.text(words));

/// Runs [length] of motion in frames, as a phone does.
Future<void> frames(WidgetTester tester, Duration length) async {
  const frame = Duration(milliseconds: 16);
  for (var run = Duration.zero; run < length; run += frame) {
    await tester.pump(frame);
  }
}

/// The app's tabs, by their word.
Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(AppTabBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}
