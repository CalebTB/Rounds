import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/photo_album.dart';
import '../shared/event_photo_tile.dart';
import '../shared/photo_grid.dart';
import '../shared/photo_tile_veil.dart';
import '../viewer/open_photo.dart';
import 'album_tiles.dart';

/// A year's heading in the album (V2Album): the year in `overline` and
/// `text-muted`, `space-4` above and `space-1` in.
class AlbumYearHeading extends StatelessWidget {
  const AlbumYearHeading(this.year, {super.key});

  final int year;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.space1,
      AppSpacing.space4,
      AppSpacing.space1,
      0,
    ),
    // At the start of its line, whatever room it is given.
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: Semantics(
        header: true,
        child: Text(
          '$year',
          style: AppTextStyles.overline.copyWith(
            color: context.colors.textMuted,
          ),
        ),
      ),
    ),
  );
}

/// One event in the album (V2Album), `space-3` under what is above it: its
/// name in `headline` over [line] in `footnote` and `text-muted` ("Sat,
/// Jan 16 · 12 photos"), a chevron at the end, `space-1` in; then,
/// `space-2` under, its newest photos, three in a row (`PhotoGrid`), one
/// row or two (`albumTilesOf`).
///
/// The heading opens the event on its Photos page ([onOpen], Motion 56). A
/// photo opens full screen out of its tile (Motion 53). When the event has
/// more photos than tiles, the last tile is dimmed under how many more
/// ("+9") and opens the event too.
class AlbumEventSection extends StatelessWidget {
  const AlbumEventSection({
    super.key,
    required this.event,
    required this.line,
    required this.onOpen,
  });

  final AlbumEvent event;
  final String line;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final shown = albumTilesOf(event);
    final more = event.photoCount - shown;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          // Two lines of words can sit under `tap-min`: taps come from
          // that much room all the same.
          TapSlop(
            child: Pressable(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space1,
                ),
                child: Row(
                  spacing: AppSpacing.space3,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Someone's words, which may run long: two lines,
                          // then "…", and no word broken inside itself.
                          WidestWordFits(
                            child: Text(
                              event.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.headline.copyWith(
                                color: c.text,
                              ),
                            ),
                          ),
                          Text(
                            line,
                            style: AppTextStyles.footnote.copyWith(
                              color: c.textMuted,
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
              ),
            ),
          ),
          PhotoGrid(
            tiles: [
              for (final (place, photo) in event.newest.take(shown).indexed)
                if (more > 0 && place == shown - 1)
                  EventPhotoTile(
                    key: ValueKey(photo.id),
                    photo: photo,
                    over: PhotoTileMore(more),
                    semanticLabel: strings.photosAlbumMore(more, event.title),
                    onTap: (_) => onOpen(),
                  )
                else
                  EventPhotoTile(
                    key: ValueKey(photo.id),
                    photo: photo,
                    semanticLabel: strings.photosAlbumPhoto(event.title),
                    onTap: (tile) => openPhoto(tile, photo),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}
