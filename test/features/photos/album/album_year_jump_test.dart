// The album's jump by year (photos-1 Part D, Motion 56 "Through the
// album": a year chip fills, and the list glides to that year).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/photos/album/album_event_section.dart';
import 'package:rounds/features/photos/album/album_year_chips.dart';

import '../../../support/app_harness.dart';
import 'album_test_kit.dart';

Finder _pill(int year) => find.descendant(
  of: find.byType(AlbumYearChips),
  matching: find.widgetWithText(Pressable, '$year'),
);

bool _filled(WidgetTester tester, int year) =>
    tester.widget<Pressable>(_pill(year)).selected ?? false;

Finder _heading(int year) => onAlbum(
  find.byWidgetPredicate(
    (widget) => widget is AlbumYearHeading && widget.year == year,
  ),
);

Finder get _list => onAlbum(find.byType(CustomScrollView));

double _listTop(WidgetTester tester) => tester.getTopLeft(_list).dy;

double _offset(WidgetTester tester) =>
    tester.widget<CustomScrollView>(_list).controller!.offset;

void _reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  testWidgets('the newest year is filled, and a year’s pill glides the list '
      'to that year', (tester) async {
    final album = AlbumWorld(album: boardAlbum);
    await album.pump(tester);
    await album.open(tester);

    expect(_filled(tester, 2027), isTrue);
    expect(_filled(tester, 2026), isFalse);

    await tester.tap(_pill(2026));
    await tester.pump();
    // The pill fills at once; the list is still on its way.
    expect(_filled(tester, 2026), isTrue);
    expect(_filled(tester, 2027), isFalse);
    final before = _offset(tester);
    await tester.pump(AppDurations.durationBase ~/ 2);
    expect(_offset(tester), greaterThan(before));
    await tester.pumpAndSettle();

    // 2026's heading sits at the top of the list, or the list is at its
    // end when the year is too short to reach it.
    final position = tester
        .widget<CustomScrollView>(_list)
        .controller!
        .position;
    final atTop =
        (tester.getTopLeft(_heading(2026)).dy - _listTop(tester)).abs() < 1;
    expect(atTop || position.pixels == position.maxScrollExtent, isTrue);
    expect(_filled(tester, 2026), isTrue);
    // The title stays put while the list moves (V2AlbumYear).
    expect(
      onAlbum(find.text(strings.photosAlbumTitle)).hitTestable(),
      findsOneWidget,
    );

    await tester.tap(_pill(2027));
    await tester.pumpAndSettle();
    expect(_offset(tester), 0);
    expect(_filled(tester, 2027), isTrue);
  });

  testWidgets('a long jump lands on the year’s heading, and makes only the '
      'events near the screen', (tester) async {
    final album = AlbumWorld(album: longAlbum());
    await album.pump(tester);
    await album.open(tester);

    expect(
      onAlbum(find.byType(AlbumEventSection)).evaluate().length,
      lessThan(12),
    );

    await tester.tap(_pill(2025));
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(_heading(2025)).dy,
      moreOrLessEquals(_listTop(tester), epsilon: 1),
    );
    expect(_filled(tester, 2025), isTrue);
    expect(sectionOf('Night 0 of 2025'), findsOneWidget);
    expect(
      onAlbum(find.byType(AlbumEventSection)).evaluate().length,
      lessThan(12),
    );

    await tester.tap(_pill(2026));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(_heading(2026)).dy,
      moreOrLessEquals(_listTop(tester), epsilon: 1),
    );
    expect(_filled(tester, 2026), isTrue);
  });

  testWidgets('the fill follows the list: scroll into a year by hand and '
      'its pill fills', (tester) async {
    final album = AlbumWorld(album: longAlbum());
    await album.pump(tester);
    await album.open(tester);

    // Drag until 2026's heading has passed the top of the list.
    for (var i = 0; i < 40 && !_filled(tester, 2026); i++) {
      await tester.drag(_list, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(_filled(tester, 2026), isTrue);
    expect(_filled(tester, 2027), isFalse);

    // And back: 2027 fills again.
    for (var i = 0; i < 40 && !_filled(tester, 2027); i++) {
      await tester.drag(_list, const Offset(0, 300));
      await tester.pumpAndSettle();
    }
    expect(_filled(tester, 2027), isTrue);

    // The end of the list is the last year's, however short it is.
    await tester.fling(_list, const Offset(0, -4000), 20000);
    await tester.pumpAndSettle();
    for (var i = 0; i < 60 && !_filled(tester, 2025); i++) {
      await tester.drag(_list, const Offset(0, -600));
      await tester.pumpAndSettle();
    }
    final position = tester
        .widget<CustomScrollView>(_list)
        .controller!
        .position;
    await tester.drag(_list, const Offset(0, -20000));
    await tester.pumpAndSettle();
    expect(position.pixels, position.maxScrollExtent);
    expect(_filled(tester, 2025), isTrue);
  });

  testWidgets('a finger on the list takes it over from a glide', (
    tester,
  ) async {
    final album = AlbumWorld(album: longAlbum());
    await album.pump(tester);
    await album.open(tester);

    await tester.tap(_pill(2026));
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 3);
    final finger = await tester.startGesture(tester.getCenter(_list));
    await tester.pump();
    final held = _offset(tester);
    await tester.pump(AppDurations.durationBase);
    expect(_offset(tester), held);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('with Reduce Motion on the list jumps with a crossfade', (
    tester,
  ) async {
    _reduceMotion(tester);
    final album = AlbumWorld(album: longAlbum());
    await album.pump(tester);
    await album.open(tester);

    await tester.tap(_pill(2025));
    await tester.pump();
    final start = _offset(tester);
    double shown() => tester
        .widget<Opacity>(
          find.ancestor(of: _list, matching: find.byType(Opacity)).first,
        )
        .opacity;
    // The list fades down where it is, with no slide.
    await tester.pump(AppDurations.durationFast ~/ 4);
    expect(_offset(tester), start);
    expect(shown(), lessThan(1));
    await tester.pumpAndSettle();

    expect(shown(), 1);
    expect(
      tester.getTopLeft(_heading(2025)).dy,
      moreOrLessEquals(_listTop(tester), epsilon: 1),
    );
    expect(_filled(tester, 2025), isTrue);
  });

  testWidgets('with Reduce Motion on, a finger on the list mid-jump leaves '
      'it showing in full', (tester) async {
    _reduceMotion(tester);
    final album = AlbumWorld(album: longAlbum());
    await album.pump(tester);
    await album.open(tester);
    double shown() => tester
        .widget<Opacity>(
          find.ancestor(of: _list, matching: find.byType(Opacity)).first,
        )
        .opacity;

    await tester.tap(_pill(2025));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 4);
    expect(shown(), lessThan(1));
    final start = _offset(tester);

    // A touch that doesn't scroll: the jump is off, and nothing stays
    // faded.
    final finger = await tester.startGesture(tester.getCenter(_list));
    await tester.pump();
    expect(shown(), 1);
    await finger.up();
    await tester.pumpAndSettle();
    expect(shown(), 1);
    expect(_offset(tester), start);
  });

  testWidgets('the pills read as a set, each a button that says when it is '
      'picked', (tester) async {
    final album = AlbumWorld(album: boardAlbum);
    await album.pump(tester);
    await album.open(tester);

    expect(
      find.bySemanticsLabel(strings.photosAlbumYearsLabel),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(_pill(2027)),
      isSemantics(isButton: true, isSelected: true, label: '2027'),
    );
    expect(
      tester.getSemantics(_pill(2026)),
      isSemantics(isButton: true, isSelected: false, label: '2026'),
    );
    // A pill takes taps from at least the smallest tap size.
    expect(
      tester.getSize(_pill(2026)).height,
      greaterThanOrEqualTo(AppSizes.buttonSm),
    );
  });
}
