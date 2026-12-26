import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/time_zone_provider.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/tab_of_page.dart';
import '../../../core/navigation/tab_switch.dart';
import '../../../core/setup/setup_gate.dart';
import '../../../core/state/while_shown.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../crew/crew_providers.dart';
import '../../events/events_view.dart';
import '../data/photo_album.dart';
import '../data/photo_reads.dart';
import '../data/photos_pass.dart';
import 'album_body.dart';
import 'album_empty.dart';
import 'album_route.dart';
import 'album_skeleton.dart';
import 'album_title.dart';
import 'album_words.dart';
import 'album_years.dart';

/// A group's album (V2Album, photos-1 Part D): every event of the group
/// that has photos, newest first, under its year, with a jump by year.
/// Pushed inside the tab it was opened from, keeping the tab bar, from the
/// album's card on Crew (`AlbumCrewCard`) and its row in Group settings
/// (`AlbumManageRow`); back names the one it came from.
///
/// It shows what the person may see: the server leaves out events they
/// can't open and photos they reported (`photo_album`). While it shows it
/// is heard live, so a friend's new photo lands without a pull down
/// (`livePhotoAlbumProvider`); a pull down reads it again too.
///
/// The first load shows the skeleton, after the quiet start
/// (V2AlbumLoading); a failed one the error state with Try again; an album
/// with nothing in it the empty state (V2AlbumEmpty). Once the group's
/// Rounds+ has ended the line that says so sits under the title
/// (V2AlbumLapsed).
class PhotoAlbumScreen extends ConsumerWidget {
  const PhotoAlbumScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: albumBackLabel(context, strings),
        onBack: () => _back(context),
      ),
      body: WhileShown(
        listen: livePhotoAlbumProvider(groupId),
        child: _AlbumLoad(groupId: groupId),
      ),
    );
  }

  /// Back to the page under this one, or its tab's root when nothing is.
  static void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(tabOfPage(context).path);
    }
  }
}

class _AlbumLoad extends ConsumerWidget {
  const _AlbumLoad({required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final read = ref.watch(photoAlbumProvider(groupId));
    final album = read.value;
    final pass = ref.watch(photosPassProvider(groupId)).value;
    final isCurrentGroup = ref.watch(currentGroupIdProvider) == groupId;
    final title = AlbumTitle(
      groupId: groupId,
      subtitle: strings.albumSubtitle(
        groupName: ref.watch(crewGroupProvider(groupId)).value?.name,
        album: album,
      ),
      pass: pass,
    );
    return LoadView(
      hasContent: album != null,
      failed: read.hasError && album == null,
      working: read.isLoading,
      onRefresh: () {
        ref.invalidate(photosPassProvider(groupId));
        return ref.refresh(photoAlbumProvider(groupId).future);
      },
      onRetry: () => ref.invalidate(photoAlbumProvider(groupId)),
      content: (context) => album!.events.isEmpty
          ? AppCenteredBody(
              header: title,
              child: AlbumEmpty(
                onPickPast: _pickPast(context, ref, pass, isCurrentGroup),
              ),
            )
          : _AlbumPhotos(title: title, album: album),
      loading: (context) => SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [title, const AlbumSkeleton()],
          ),
        ),
      ),
      failure: (context, {required onRetry, required retrying}) =>
          AppCenteredBody(
            header: title,
            child: ErrorState(
              title: strings.photosAlbumLoadFailedTitle,
              message: strings.photosAlbumLoadFailedMessage,
              retrying: retrying,
              onRetry: onRetry,
            ),
          ),
    );
  }

  /// What Pick a past event does, or null when it can't help: the group's
  /// Rounds+ has ended, or this isn't the group the tabs are showing.
  VoidCallback? _pickPast(
    BuildContext context,
    WidgetRef ref,
    PhotosPass? pass,
    bool isCurrentGroup,
  ) {
    if (pass?.state != PhotosPassState.on || !isCurrentGroup) return null;
    return () {
      ref.read(eventsViewProvider.notifier).pick(EventsView.past);
      // The tab bar's own switch, so it crossfades as a tap on Events
      // does (Motion 9), landing on the list.
      TabSwitch.of(context).open(AppRoutes.events, toRoot: true);
    };
  }
}

/// The album's events, by year on this phone's calendar.
class _AlbumPhotos extends ConsumerWidget {
  const _AlbumPhotos({required this.title, required this.album});

  final Widget title;
  final PhotoAlbum album;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final zone = ref.watch(phoneTimeZoneProvider);
    return AlbumBody(
      title: title,
      years: albumYears(album, zone),
      lineOf: (event) => strings.albumEventLine(event, zone),
      onOpenEvent: (event) => openAlbumEvent(context, event.eventId),
    );
  }
}
