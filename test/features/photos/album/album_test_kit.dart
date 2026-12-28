import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/photos/album/album_event_section.dart';
import 'package:rounds/features/photos/album/photo_album_screen.dart';
import 'package:rounds/features/photos/data/photo_album.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';

import '../../../support/fake_group_limits_repository.dart';
import '../../../support/fake_pass_repository.dart';
import '../../../support/app_harness.dart';
import '../../../support/fake_event_photos.dart';
import '../../event/event_test_kit.dart';

export '../../event/event_test_kit.dart' show sam, taylor, zone;

/// An event in the album: [count] photos on [day], the newest six of them
/// sent, as `photo_album` sends them.
AlbumEvent albumEvent(String id, String title, CalendarDay? day, int count) =>
    AlbumEvent(
      eventId: id,
      title: title,
      start: day == null ? null : StartsOn(day),
      photoCount: count,
      newest: [
        for (var n = 0; n < count && n < albumPhotosPerEvent; n++)
          photoOf('$id-$n', eventId: id, minutesAgo: n),
      ],
    );

/// The album V2Album draws: 85 photos from 4 events, over two years.
final boardAlbum = PhotoAlbum([
  albumEvent('cabin', 'Snow cabin', const CalendarDay(2027, 1, 16), 12),
  albumEvent('nye', 'New Year’s Eve', const CalendarDay(2026, 12, 31), 31),
  albumEvent(
    'friendsgiving',
    'Friendsgiving',
    const CalendarDay(2026, 11, 28),
    18,
  ),
  albumEvent('bonfire', 'Bonfire night', const CalendarDay(2026, 10, 17), 24),
]);

/// An album long enough to jump through: [perYear] events in each of
/// [years], newest year first, a month apart.
PhotoAlbum longAlbum({
  List<int> years = const [2027, 2026, 2025],
  int perYear = 12,
}) => PhotoAlbum([
  for (final year in years)
    for (var n = 0; n < perYear; n++)
      albumEvent(
        'e$year-$n',
        'Night $n of $year',
        CalendarDay(year, 12 - n, 5),
        4,
      ),
]);

/// "The Usuals" with [me] signed in, its album and its Rounds+.
class AlbumWorld {
  AlbumWorld({
    TestPerson? me,
    List<TestPerson>? members,
    PhotoAlbum? album,
    PhotosPass? pass,
  }) : world = EventWorld(me ?? taylor, members: members) {
    photos = FakeEventPhotos(
      albums: {world.groupId: ?album},
      passes: {world.groupId: ?pass},
    );
    final hasPlus = pass == null || pass.state == PhotosPassState.on;
    groupLimits = FakeGroupLimitsRepository(
      limits: hasPlus ? fakePlusGroupLimits : fakeFreeGroupLimits,
    );
  }

  final EventWorld world;
  late final FakeEventPhotos photos;

  /// Rounds+ as Group settings' rows read it, on or not as the photos' own
  /// pass is.
  late final FakeGroupLimitsRepository groupLimits;

  /// Who bought it, for the shots that show Group settings; nobody unless
  /// one says.
  final passes = FakePassRepository();

  String get groupId => world.groupId;

  Future<void> pump(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
  }) => pumpApp(
    tester,
    auth: world.auth,
    crew: world.crew,
    events: world.events,
    clock: world.clock,
    timeZone: zone,
    eventPhotos: photos,
    groupLimits: groupLimits,
    passes: passes,
    phone: phone,
    textScale: textScale,
  );

  /// Opens the album inside [tab], as a link does, and lets it settle
  /// unless [settle] is false.
  Future<void> open(
    WidgetTester tester, {
    String tab = AppRoutes.crew,
    bool settle = true,
  }) async {
    GoRouter.of(
      tester.element(find.byType(AppTabBar)),
    ).go(AppRoutes.albumOn(tab, groupId));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }
}

/// [finder] on the album only, not on the page under it.
Finder onAlbum(Finder finder) =>
    find.descendant(of: find.byType(PhotoAlbumScreen), matching: finder);

/// The album's section for the event called [title].
Finder sectionOf(String title) =>
    onAlbum(find.widgetWithText(AlbumEventSection, title));

/// Rounds+ that ended on Dec 1, 2026.
final lapsed = PhotosPass(
  PhotosPassState.lapsed,
  endedAt: DateTime.utc(2026, 12, 1),
);
