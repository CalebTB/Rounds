import 'package:material_ui/material_ui.dart';

import '../../../core/theme/collage_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/event_photo.dart';
import '../shared/event_photo_tile.dart';
import '../shared/photo_grid.dart';
import 'collage_badge.dart';
import 'collage_picks.dart';

/// Picking the photos for a collage (V2CollagePick, V2CollagePickFull):
/// how many of six, over every photo of the event. A tap picks one, and
/// its number says its place in the collage; another tap takes it out.
/// With six picked the rest fade back and wait until one is taken out.
///
/// The count stays put while the photos scroll under it.
class CollagePickPage extends StatelessWidget {
  const CollagePickPage({
    super.key,
    required this.gridKey,
    required this.photos,
    required this.picks,
    required this.labelOf,
    required this.onTap,
    required this.onCancel,
    required this.onNext,
  });

  /// On what the photos scroll in, for whether one is in sight.
  final Key gridKey;

  /// Newest first, as the event shows them.
  final List<EventPhoto> photos;
  final CollagePicks picks;

  /// What a screen reader says for a photo.
  final String Function(EventPhoto photo) labelOf;
  final ValueChanged<EventPhoto> onTap;
  final VoidCallback onCancel;

  /// Null until a photo is picked.
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final places = {for (var i = 0; i < photos.length; i++) photos[i].id: i};
    return AppScreen(
      topBar: AppTopBar.form(
        title: strings.collageTitle,
        onCancel: onCancel,
        actionLabel: strings.collageNext,
        onAction: onNext,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ContentMargins(
            child: Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.space1,
                bottom: AppSpacing.space3,
              ),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  picks.isFull
                      ? strings.collagePickedAll(
                          picks.count,
                          CollageAmounts.most,
                        )
                      : strings.collagePicked(picks.count, CollageAmounts.most),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.callout.copyWith(
                    color: context.colors.textMuted,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: CustomScrollView(
              key: gridKey,
              slivers: [
                SliverPhotoGrid(
                  count: photos.length,
                  indexOfKey: (key) =>
                      key is ValueKey<String> ? places[key.value] : null,
                  tile: (context, index) => _tile(context, photos[index]),
                ),
                SliverPadding(
                  padding: EdgeInsets.only(
                    bottom:
                        MediaQuery.paddingOf(context).bottom +
                        AppSpacing.space6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, EventPhoto photo) {
    final number = picks.numberOf(photo.id);
    final waits = number == null && picks.isFull;
    final label = labelOf(photo);
    return MergeSemantics(
      key: ValueKey(photo.id),
      child: Semantics(
        checked: number != null,
        enabled: !waits,
        child: EventPhotoTile(
          photo: photo,
          radius: 0,
          semanticLabel: number == null
              ? label
              : AppLocalizations.of(context).collagePhotoPicked(label, number),
          onTap: waits ? null : (_) => onTap(photo),
          over: CollageTileCover(number: number, waits: waits),
        ),
      ),
    );
  }
}
