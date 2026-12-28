import 'package:material_ui/material_ui.dart';

import '../../../core/theme/collage_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/top_bar/form_bar_row.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'collage_drawing.dart';
import 'collage_layout.dart';
import 'collage_layout_choice.dart';
import 'collage_picture.dart';

/// The collage, its three layouts and Share (V2CollageGrid, V2CollageBig,
/// V2CollagePrints, V2CollageSix).
///
/// The collage takes no more than `CollageAmounts.shareOfRoom` of the
/// screen, so the layouts and Share show under it on a small phone; at the
/// largest text the layouts scroll.
class CollageLayPage extends StatelessWidget {
  const CollageLayPage({
    super.key,
    required this.pictureKey,
    required this.shareKey,
    required this.toastKey,
    required this.layout,
    required this.photos,
    required this.words,
    required this.photosAway,
    required this.making,
    required this.onBack,
    required this.onLayout,
    required this.onShare,
  });

  final GlobalKey<CollagePictureState> pictureKey;

  /// On the Share button, for an iPad's share sheet to point at.
  final GlobalKey shareKey;

  /// Inside the page's toasts.
  final GlobalKey toastKey;
  final CollageLayout layout;
  final List<CollagePhoto> photos;
  final CollageWords words;
  final bool photosAway;

  /// Whether the picture to share is being made.
  final bool making;
  final VoidCallback onBack;
  final ValueChanged<CollageLayout> onLayout;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AppScreen(
      topBar: _BackBar(
        title: strings.collageTitle,
        parent: strings.collageBack,
        onBack: onBack,
      ),
      body: LayoutBuilder(
        builder: (context, room) => PinnedActionBody(
          margin: AppSpacing.space4,
          actionGap: AppSpacing.space3,
          content: Column(
            key: toastKey,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.space5,
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: room.maxHeight * CollageAmounts.shareOfRoom,
                  ),
                  child: CollagePicture(
                    key: pictureKey,
                    layout: layout,
                    photos: photos,
                    words: words,
                    photosAway: photosAway,
                    semanticLabel: strings.collageLabel(
                      photos.length,
                      words.title,
                    ),
                  ),
                ),
              ),
              CollageLayoutChoice(picked: layout, onPicked: onLayout),
            ],
          ),
          action: AppButton(
            key: shareKey,
            label: strings.collageShare,
            icon: AppIcons.share,
            loading: making,
            loadingLabel: strings.collageMaking,
            onPressed: onShare,
          ),
        ),
      ),
    );
  }
}

/// Back to the photos in `body`, and the title in the middle of the bar
/// (V2CollageGrid). At large text the title goes under, as a form's does.
class _BackBar extends StatelessWidget {
  const _BackBar({
    required this.title,
    required this.parent,
    required this.onBack,
  });

  final String title;
  final String parent;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ColoredBox(
      color: c.bg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.topBar),
            child: FormBarRow(
              start: Pressable(
                onTap: onBack,
                semanticLabel: AppLocalizations.of(context).topBarBack(parent),
                child: ExcludeSemantics(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: AppSizes.tapMin,
                      minHeight: AppSizes.tapMin,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(AppIcons.back, color: c.text),
                        Flexible(
                          child: Text(
                            parent,
                            style: AppTextStyles.body.copyWith(color: c.text),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              title: Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headline.copyWith(color: c.text),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
