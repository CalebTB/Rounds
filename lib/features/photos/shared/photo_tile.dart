import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// One square photo, wherever photos show together: an event's Photos page,
/// the album, the chat's card, the collage's and the cover's pickers
/// (V2PhotosAll, V2Album).
///
/// [image] fills the square from its middle. Until it is there, and when it
/// can't load, the square is `fill`; as it loads it fades in over that in
/// `duration-fast` (Motion 56), and one already loaded shows at once. [over] is drawn on top, edge to edge,
/// such as a [PhotoTileVeil]. It takes the width it is given; [radius] is
/// 0 on a page that runs edge to edge and `radius-xs` elsewhere.
///
/// For a photo on an event use `EventPhotoTile`, which finds its picture.
class PhotoTile extends StatelessWidget {
  const PhotoTile({
    super.key,
    this.image,
    this.radius = AppRadii.radiusXs,
    this.over,
    this.onTap,
    this.semanticLabel,
  });

  final ImageProvider? image;
  final double radius;
  final Widget? over;
  final VoidCallback? onTap;

  /// What a screen reader says for the photo. Null hides it, for a tile
  /// whose card already says what it is.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final image = this.image;
    final over = this.over;
    final tile = AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: ColoredBox(
          color: context.colors.fill,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (image != null)
                Image(
                  image: image,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  excludeFromSemantics: true,
                  frameBuilder: (context, child, frame, synchronous) =>
                      synchronous
                      ? child
                      : AnimatedOpacity(
                          opacity: frame == null ? 0 : 1,
                          duration: AppDurations.durationFast,
                          child: child,
                        ),
                  errorBuilder: (context, error, stack) =>
                      const SizedBox.shrink(),
                ),
              ?over,
            ],
          ),
        ),
      ),
    );
    if (onTap != null) {
      return Pressable(onTap: onTap, semanticLabel: semanticLabel, child: tile);
    }
    final label = semanticLabel;
    if (label == null) return ExcludeSemantics(child: tile);
    return Semantics(image: true, label: label, child: tile);
  }
}

/// A square standing in for a photo on its way (V2PhotosLoading,
/// V2AlbumLoading).
class PhotoTileSkeleton extends StatelessWidget {
  const PhotoTileSkeleton({super.key, this.radius = AppRadii.radiusXs});

  final double radius;

  @override
  Widget build(BuildContext context) =>
      SkeletonPulse(child: PhotoTile(radius: radius));
}
