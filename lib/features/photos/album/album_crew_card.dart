import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/state/while_shown.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/photo_album.dart';
import '../data/photo_reads.dart';
import '../shared/event_photo_tile.dart';
import '../shared/photo_grid.dart';
import 'album_route.dart';
import 'album_tiles.dart';

/// The album's card on the Crew tab (V2AlbumCrew), under the crew chat's
/// card and above Birthdays, `space-3` under what is above it: on
/// `surface` with the `outline` edge and `radius-lg`; "Album" in
/// `body-strong` over "85 photos · newest from Snow cabin" in `footnote`
/// and `text-muted`, a chevron at the end; `space-3` under, four photos in
/// a row (`albumCardPhotosOf`). The whole card opens the album (Motion
/// 56), and a screen reader hears it as one button, "Album, 85 photos".
///
/// It is there once the album has a photo, so a group without Rounds+,
/// which has none, never sees it. It reads the album itself
/// (`photoAlbumProvider`), opens under the chat's card when that lands
/// (`Unfold`), and while the tab shows it is heard live, so a new photo
/// shows without a pull down.
class AlbumCrewCard extends ConsumerStatefulWidget {
  const AlbumCrewCard({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<AlbumCrewCard> createState() => _AlbumCrewCardState();
}

class _AlbumCrewCardState extends ConsumerState<AlbumCrewCard> {
  /// The last album with photos, which the card keeps showing while it
  /// folds away after the last photo is removed.
  PhotoAlbum? _shown;

  @override
  void didUpdateWidget(AlbumCrewCard old) {
    super.didUpdateWidget(old);
    if (old.groupId != widget.groupId) _shown = null;
  }

  @override
  Widget build(BuildContext context) {
    final album = ref.watch(photoAlbumProvider(widget.groupId)).value;
    final has = album != null && album.events.isNotEmpty;
    if (has) _shown = album;
    final shown = _shown;
    return WhileShown(
      listen: livePhotoAlbumProvider(widget.groupId),
      child: Unfold(
        open: has,
        child: shown == null
            ? const SizedBox.shrink()
            : _Card(
                album: shown,
                onTap: () => unawaited(
                  openAlbum(context, widget.groupId, from: AlbumFrom.crew),
                ),
              ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.album, required this.onTap});

  /// With at least one event.
  final PhotoAlbum album;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final count = album.photoCount;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.space3),
      child: Pressable(
        onTap: onTap,
        semanticLabel: strings.photosAlbumCardLabel(count),
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(AppRadii.radiusLg),
              border: Border.all(color: c.outline),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.space4,
                AppSpacing.space3,
                AppSpacing.space4,
                AppSpacing.space4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space3,
                children: [
                  Row(
                    spacing: AppSpacing.space3,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              strings.photosAlbumTitle,
                              style: AppTextStyles.bodyStrong.copyWith(
                                color: c.text,
                              ),
                            ),
                            WidestWordFits(
                              child: Text(
                                strings.photosAlbumCardLine(
                                  count,
                                  album.events.first.title,
                                ),
                                style: AppTextStyles.footnote.copyWith(
                                  color: c.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppIcon(
                        AppIcons.chevronForward,
                        size: AppSizes.iconSm,
                        color: c.textSubtle,
                      ),
                    ],
                  ),
                  PhotoGrid(
                    columns: albumCardPhotos,
                    tiles: [
                      for (final photo in albumCardPhotosOf(album))
                        EventPhotoTile(key: ValueKey(photo.id), photo: photo),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
