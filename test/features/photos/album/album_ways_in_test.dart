// The ways into the album and out of it (photos-1 Part D): its card on
// Crew (V2AlbumCrew), its row in Group settings (V2AlbumManage), and an
// event's Photos page from it (Motion 56).
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/list_row/list_group_position.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_chat_card.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/manage/manage_mute_row.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/photos/album/album_crew_card.dart';
import 'package:rounds/features/photos/album/album_manage_row.dart';
import 'package:rounds/features/photos/album/photo_album_screen.dart';
import 'package:rounds/features/photos/data/photo_album.dart';
import 'package:rounds/features/photos/data/photos_pass.dart';
import 'package:rounds/features/photos/event/event_photos_screen.dart';
import 'package:rounds/features/photos/shared/event_photo_tile.dart';
import 'package:rounds/features/photos/viewer/photo_viewer_screen.dart';

import '../../../support/app_harness.dart';
import '../../crew/crew_test_kit.dart';
import '../../manage/manage_test_kit.dart' hide sam;
import 'album_test_kit.dart';

Finder get _card => onCrew(find.byType(AlbumCrewCard));

/// Whether the Crew card or the Group settings row is unfolded.
bool _open(WidgetTester tester, Finder within) => tester
    .widget<Unfold>(
      find.descendant(of: within, matching: find.byType(Unfold)).first,
    )
    .open;

String _backLabel(WidgetTester tester) =>
    tester.widget<TopBarBack>(onAlbum(find.byType(TopBarBack))).parent;

void main() {
  group('the card on Crew', () {
    testWidgets('shows what the album holds, under the crew chat, and opens '
        'the album', (tester) async {
      final album = AlbumWorld(album: boardAlbum);
      await album.pump(tester);
      await openCrew(tester);

      expect(_open(tester, _card), isTrue);
      expect(
        find.descendant(
          of: _card,
          matching: find.text(strings.photosAlbumTitle),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _card,
          matching: find.text('85 photos · newest from Snow cabin'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: _card, matching: find.byType(EventPhotoTile)),
        findsNWidgets(4),
      );
      expect(
        tester.getTopLeft(_card).dy,
        greaterThanOrEqualTo(
          tester.getBottomLeft(onCrew(find.byType(CrewChatCard))).dy,
        ),
      );
      expect(find.bySemanticsLabel('Album, 85 photos'), findsOneWidget);

      await tester.tap(_card);
      await tester.pumpAndSettle();
      expect(find.byType(PhotoAlbumScreen).hitTestable(), findsOneWidget);
      expect(_backLabel(tester), strings.tabCrew);

      // Back comes to Crew again.
      await tester.tap(onAlbum(find.byType(TopBarBack)));
      await tester.pumpAndSettle();
      expect(find.byType(PhotoAlbumScreen), findsNothing);
      expect(find.byType(CrewScreen).hitTestable(), findsOneWidget);
    });

    testWidgets('is not there until the album has a photo, and unfolds '
        'when one lands', (tester) async {
      final album = AlbumWorld();
      await album.pump(tester);
      await openCrew(tester);
      expect(_open(tester, _card), isFalse);
      expect(find.text(strings.photosAlbumTitle).hitTestable(), findsNothing);

      album.photos.albums = {album.groupId: boardAlbum};
      album.photos.heard('cabin');
      await tester.pumpAndSettle();
      expect(_open(tester, _card), isTrue);
      expect(
        find.text('85 photos · newest from Snow cabin').hitTestable(),
        findsOneWidget,
      );
    });

    testWidgets('shows for someone alone in their group too', (tester) async {
      final album = AlbumWorld(members: [taylor], album: boardAlbum);
      await album.pump(tester);
      await openCrew(tester);
      expect(onCrew(find.byType(CrewChatCard)), findsNothing);
      expect(_open(tester, _card), isTrue);
    });

    testWidgets('one photo reads as one', (tester) async {
      final album = AlbumWorld(
        album: PhotoAlbum([albumEvent('solo', 'Dog walk', null, 1)]),
      );
      await album.pump(tester);
      await openCrew(tester);
      expect(
        find.text('1 photo · newest from Dog walk').hitTestable(),
        findsOneWidget,
      );
      expect(
        find.descendant(of: _card, matching: find.byType(EventPhotoTile)),
        findsOneWidget,
      );
    });
  });

  group('the row in Group settings', () {
    Finder row() => manageRow(strings.photosAlbumTitle);

    testWidgets('a member sees it over Mute this group, and it opens the '
        'album', (tester) async {
      final album = AlbumWorld(album: boardAlbum);
      await album.pump(tester);
      await openManage(tester);

      expect(_open(tester, onManage(find.byType(AlbumManageRow))), isTrue);
      expect(
        find.descendant(
          of: row(),
          matching: find.text('85 photos from 4 events'),
        ),
        findsOneWidget,
      );
      expect(
        tester.getBottomLeft(row()).dy,
        lessThanOrEqualTo(
          tester.getTopLeft(onManage(find.byType(ManageMuteRow))).dy,
        ),
      );

      await tapAndSettle(tester, row());
      expect(find.byType(PhotoAlbumScreen).hitTestable(), findsOneWidget);
      expect(_backLabel(tester), strings.manageTitle);

      await tester.tap(onAlbum(find.byType(TopBarBack)));
      await tester.pumpAndSettle();
      expect(find.byType(PhotoAlbumScreen), findsNothing);
      expect(find.byType(ManageScreen).hitTestable(), findsOneWidget);
    });

    testWidgets('the owner sees it too, over Mute this group', (tester) async {
      final album = AlbumWorld(me: sam, album: boardAlbum);
      await album.pump(tester);
      await openManage(tester);

      expect(_open(tester, onManage(find.byType(AlbumManageRow))), isTrue);
      expect(
        tester.getBottomLeft(row()).dy,
        lessThanOrEqualTo(
          tester.getTopLeft(onManage(find.byType(ManageMuteRow))).dy,
        ),
      );
    });

    testWidgets('the owner’s row has a hairline on its top edge', (
      tester,
    ) async {
      // The one drawn round the row: nothing may clip it, and the row draws
      // none of its own, which `Unfold` would cut.
      Finder lines() => find.descendant(
        of: onManage(find.byType(AlbumManageRow)),
        matching: find.byType(Divider),
      );
      final album = AlbumWorld(me: sam, album: boardAlbum);
      await album.pump(tester);
      await openManage(tester);
      expect(lines(), findsOneWidget);
      expect(
        find.ancestor(of: lines(), matching: find.byType(Unfold)),
        findsNothing,
      );
      expect(tester.getRect(lines()).top, tester.getRect(row()).top);
    });

    testWidgets('a member’s row is the first of its group, so it has no '
        'hairline', (tester) async {
      final album = AlbumWorld(album: boardAlbum);
      await album.pump(tester);
      await openManage(tester);
      // Mute this group's own is under it, in the same widget.
      expect(
        find.descendant(
          of: find.descendant(
            of: onManage(find.byType(AlbumManageRow)),
            matching: find.byType(UnfoldingRow),
          ),
          matching: find.byType(Divider),
        ),
        findsNothing,
      );
    });

    testWidgets('says so while the album is empty', (tester) async {
      final album = AlbumWorld();
      await album.pump(tester);
      await openManage(tester);
      expect(
        find.descendant(
          of: row(),
          matching: find.text(strings.photosAlbumNone),
        ),
        findsOneWidget,
      );
    });

    testWidgets('stays once Rounds+ has ended, while there are photos', (
      tester,
    ) async {
      final album = AlbumWorld(album: boardAlbum, pass: lapsed);
      await album.pump(tester);
      await openManage(tester);
      expect(_open(tester, onManage(find.byType(AlbumManageRow))), isTrue);
    });

    testWidgets('goes once Rounds+ has ended with nothing in the album', (
      tester,
    ) async {
      final album = AlbumWorld(pass: lapsed);
      await album.pump(tester);
      await openManage(tester);
      expect(_open(tester, onManage(find.byType(AlbumManageRow))), isFalse);
    });

    testWidgets('a group that never had Rounds+ has no row, and Mute this '
        'group is the first of its rows again', (tester) async {
      final album = AlbumWorld(pass: const PhotosPass(PhotosPassState.never));
      await album.pump(tester);
      await openManage(tester);

      expect(_open(tester, onManage(find.byType(AlbumManageRow))), isFalse);
      final mute = onManage(find.byType(ManageMuteRow));
      expect(ListGroupPosition.isFirstOf(tester.element(mute)), isTrue);
    });

    testWidgets('with the row there, Mute this group is no longer first', (
      tester,
    ) async {
      final album = AlbumWorld(album: boardAlbum);
      await album.pump(tester);
      await openManage(tester);
      expect(
        ListGroupPosition.isFirstOf(
          tester.element(onManage(find.byType(ManageMuteRow))),
        ),
        isFalse,
      );
    });
  });

  group('from the album', () {
    testWidgets('an event’s name opens its Photos page over the album, and '
        'back comes to the album', (tester) async {
      final album = AlbumWorld(album: boardAlbum);
      await album.pump(tester);
      await album.open(tester);

      await tester.tap(onAlbum(find.text('Snow cabin')));
      await tester.pumpAndSettle();
      final page = find.byType(EventPhotosScreen);
      expect(page.hitTestable(), findsOneWidget);
      expect(tester.widget<EventPhotosScreen>(page).eventId, 'cabin');

      GoRouter.of(tester.element(page)).pop();
      await tester.pumpAndSettle();
      expect(find.byType(EventPhotosScreen), findsNothing);
      expect(find.byType(PhotoAlbumScreen).hitTestable(), findsOneWidget);
    });

    testWidgets('the tile that counts the rest opens the Photos page too', (
      tester,
    ) async {
      final album = AlbumWorld(album: boardAlbum);
      await album.pump(tester);
      await album.open(tester);

      await tester.tap(
        find.descendant(of: sectionOf('Snow cabin'), matching: find.text('+9')),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<EventPhotosScreen>(find.byType(EventPhotosScreen))
            .eventId,
        'cabin',
      );
    });

    testWidgets('a photo opens that photo', (tester) async {
      // The open photo closes one its event no longer has, so the event
      // has the photos its album shows.
      final cabin = boardAlbum.events.first;
      final album = AlbumWorld(album: boardAlbum)
        ..photos.byEvent = {cabin.eventId: cabin.newest};
      await album.pump(tester);
      await album.open(tester);

      await tester.tap(
        find
            .descendant(
              of: sectionOf('Snow cabin'),
              matching: find.byType(EventPhotoTile),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.byType(PhotoViewerScreen), findsOneWidget);
    });

    testWidgets('in a tab with no event pages, the event opens in Events', (
      tester,
    ) async {
      final album = AlbumWorld(album: boardAlbum);
      await album.pump(tester);
      await album.open(tester, tab: AppRoutes.money);

      await tester.tap(onAlbum(find.text('Snow cabin')));
      await tester.pumpAndSettle();
      final page = find.byType(EventPhotosScreen);
      expect(page.hitTestable(), findsOneWidget);
      expect(
        GoRouterState.of(tester.element(page)).uri.path,
        AppRoutes.eventPhotosOn(AppRoutes.events, 'cabin'),
      );
    });

    testWidgets('opened by a link, back names the tab and goes to it', (
      tester,
    ) async {
      final album = AlbumWorld(album: boardAlbum);
      await album.pump(tester);
      await album.open(tester);
      expect(_backLabel(tester), strings.tabCrew);

      await tester.tap(onAlbum(find.byType(TopBarBack)));
      await tester.pumpAndSettle();
      expect(find.byType(PhotoAlbumScreen), findsNothing);
      expect(find.byType(CrewScreen).hitTestable(), findsOneWidget);
    });
  });
}
