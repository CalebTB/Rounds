import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/event_photo.dart';
import 'event_covers.dart';

/// "Cover" at the bottom of a photo's tile while it is its event's cover
/// (V2EventCoverUpcomingPhotos, V2EventCoverTodayPhotos), and nothing on
/// any other. It fades as the cover changes.
class CoverMark extends ConsumerWidget {
  const CoverMark({super.key, required this.photo});

  final EventPhoto photo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final isCover = ref.watch(
      eventCoverProvider(
        photo.eventId,
      ).select((cover) => cover.photoId == photo.id),
    );
    // The tile's own label says it (`EventPhotoEntryTile`).
    return ExcludeSemantics(
      child: IgnorePointer(
        child: KeptOpacity(
          opacity: isCover ? 1 : 0,
          duration: MotionPlan.fade.duration,
          curve: MotionPlan.fade.curve,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space2),
            child: Align(
              alignment: AlignmentDirectional.bottomStart,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(AppRadii.radiusPill),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: AppSizes.chipSm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.space2,
                    ),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: WidestWordFits(
                        child: Text(
                          AppLocalizations.of(context).eventCoverMark,
                          style: AppTextStyles.captionStrong.copyWith(
                            color: c.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
