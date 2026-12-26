import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../shared/photo_grid.dart';
import '../shared/photo_tile.dart';

/// The sample pictures on a free group's Photos page, a row of three with
/// a padlock over their middle (V2PhotosLocked): what the page would look
/// like. They come with the app (`assets/photos/`), each already cut
/// square the way the board frames it, and show a little faded on `fill`.
///
/// One picture to a screen reader, "Example photos": they aren't the
/// group's, and nothing here opens.
class PhotosLockedExamples extends StatelessWidget {
  const PhotosLockedExamples({super.key});

  /// The board's three, in its order: the bonfire, the friends, the
  /// marshmallow.
  static const pictures = [
    'assets/photos/example_bonfire.jpg',
    'assets/photos/example_friends.jpg',
    'assets/photos/example_smore.jpg',
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      image: true,
      label: AppLocalizations.of(context).photosLockedExamples,
      child: ExcludeSemantics(
        child: Stack(
          alignment: Alignment.center,
          children: [
            PhotoGrid(
              tiles: [
                for (final picture in pictures)
                  PhotoTile(
                    over: Image.asset(
                      picture,
                      fit: BoxFit.cover,
                      opacity: const AlwaysStoppedAnimation(
                        PhotoAmounts.lockedPhotoShown,
                      ),
                      excludeFromSemantics: true,
                    ),
                  ),
              ],
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: c.surface,
                shape: BoxShape.circle,
                boxShadow: context.shadows.shadowFloat,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: AppSizes.tapMin,
                  minHeight: AppSizes.tapMin,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: AppIcon(
                    AppIcons.lock,
                    color: c.text,
                    size: AppSizes.iconSm,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
