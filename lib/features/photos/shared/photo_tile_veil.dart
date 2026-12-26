import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Dims a tile's photo so [child], in its middle, reads on any picture: the
/// upload's ring, Try again, and "+9" (V2PhotosUploading, V2PhotosFailed,
/// V2Album). The boards lay the `scrim` on twice.
class PhotoTileVeil extends StatelessWidget {
  const PhotoTileVeil({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scrim = context.colors.scrim;
    return ColoredBox(
      color: Color.alphaBlend(scrim, scrim),
      child: Center(child: child),
    );
  }
}

/// How many more photos there are, over an event's last tile ("+9",
/// V2Album). At the largest text it shrinks to stay inside the tile.
class PhotoTileMore extends StatelessWidget {
  const PhotoTileMore(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) => PhotoTileVeil(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.space1),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          AppLocalizations.of(context).photosMore(count),
          maxLines: 1,
          style: AppTextStyles.title2.copyWith(color: context.colors.onPlum),
        ),
      ),
    ),
  );
}
