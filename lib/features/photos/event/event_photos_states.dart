import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../shared/photo_tile.dart';

/// The middle of a Photos page with no photos to show: a picture in an
/// `avatar-lg` circle, a `title-2` line, a `callout` one, and one button.
class _PhotosMessage extends StatelessWidget {
  const _PhotosMessage({
    required this.icon,
    required this.ground,
    required this.ink,
    required this.title,
    required this.message,
    this.action,
  });

  final AppIcons icon;
  final Color ground;
  final Color ink;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final action = this.action;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space6,
        AppSpacing.space4,
        AppSpacing.space6,
        AppSpacing.space8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: SizedBox.fromSize(
              size: const Size.square(AppSizes.avatarLg),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: ground,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: AppIcon(
                    icon,
                    size: PhotoAmounts.emptyIcon,
                    color: ink,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.space4,
              bottom: AppSpacing.space1,
            ),
            child: Semantics(
              header: true,
              child: WidestWordFits(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.title2.copyWith(color: c.text),
                ),
              ),
            ),
          ),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.callout.copyWith(color: c.textMuted),
          ),
          if (action != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space4),
              child: action,
            ),
        ],
      ),
    );
  }
}

/// An event with no photos yet (V2PhotosEmpty, V2PhotosLiveEmpty): the
/// photo picture on `sunny-tint`, "No photos yet", a line that fits
/// whether the event is over, and "Add photos" while this person can add
/// some ([onAdd]).
class EventPhotosEmpty extends StatelessWidget {
  const EventPhotosEmpty({super.key, required this.past, required this.onAdd});

  /// Whether the event's day is over.
  final bool past;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final add = onAdd;
    return _PhotosMessage(
      icon: AppIcons.photo,
      ground: c.sunnyTint,
      ink: c.sunnyInk,
      title: strings.photosEventEmptyTitle,
      message: past
          ? strings.photosEventEmptyPast
          : strings.photosEventEmptyLive,
      action: add == null
          ? null
          : AppButton(
              label: strings.photosEventAddPhotos,
              icon: AppIcons.plus,
              size: AppButtonSize.medium,
              onPressed: add,
            ),
    );
  }
}

/// The photos couldn't be read (V2PhotosError): the photo picture on
/// `fill`, "Couldn't load the photos" and Try again.
class EventPhotosError extends StatelessWidget {
  const EventPhotosError({
    super.key,
    required this.onRetry,
    required this.retrying,
  });

  final VoidCallback onRetry;
  final bool retrying;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return _PhotosMessage(
      icon: AppIcons.photo,
      ground: c.fill,
      ink: c.textMuted,
      title: strings.photosEventErrorTitle,
      message: strings.photosEventErrorMessage,
      action: AppButton(
        label: strings.photosEventTryAgain,
        icon: AppIcons.retry,
        size: AppButtonSize.medium,
        tone: AppButtonTone.secondary,
        loading: retrying,
        loadingLabel: strings.photosEventLoading,
        onPressed: onRetry,
      ),
    );
  }
}

/// The page while its photos load (V2PhotosLoading): a `footnote` block
/// where the count will be, inside the page's margins, then `fill`
/// squares edge to edge where the first photos will be, pulsing together.
/// Nothing for the first 300 ms, and a screen reader hears "Loading
/// photos" once.
class EventPhotosLoading extends StatelessWidget {
  const EventPhotosLoading({super.key});

  @override
  Widget build(BuildContext context) => QuietStart(
    child: Semantics(
      container: true,
      liveRegion: true,
      label: AppLocalizations.of(context).photosEventLoading,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const ContentMargins(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  AppSpacing.space2,
                  AppSpacing.space1,
                  AppSpacing.space4,
                ),
                child: SkeletonText(
                  style: AppTextStyles.footnote,
                  widthFactor: ComponentAmounts.upNextSkeletonGoingWidth,
                ),
              ),
            ),
            GridView.count(
              crossAxisCount: PhotoAmounts.columns,
              mainAxisSpacing: PhotoAmounts.pageGap,
              crossAxisSpacing: PhotoAmounts.pageGap,
              shrinkWrap: true,
              primary: false,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              children: [
                for (var i = 0; i < PhotoAmounts.pageLoadingTiles; i++)
                  const PhotoTileSkeleton(radius: 0),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
