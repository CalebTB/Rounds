import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/event_pages_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/photo_upload.dart';
import '../data/photo_uploads.dart';
import '../event/event_photo_adding.dart';
import '../event/photo_ring.dart';
import 'event_cover_picture.dart';
import 'event_covers.dart';

/// The cover across the top of an event, filling the room it is given
/// (V2EventCoverUpcoming, V2EventCover), and, on the phone of the host who
/// picked it, how it is getting on: a ring while it goes up
/// (V2CoverUploading), and what went wrong with Try again
/// (V2CoverFailed). Nobody else sees either.
///
/// It takes no touches but Try again's, so the page under it scrolls and
/// can be pulled down from there. It is what a card's picture grows into
/// (Motion 61, `CardOpenPicture`).
class EventCoverTop extends ConsumerWidget {
  const EventCoverTop({super.key, required this.eventId, this.onNeeds});

  final String eventId;

  /// Told how tall what it has to say is, and 0 once it says nothing, for
  /// the room it is given to be at least that (`EventPagesController`).
  final ValueChanged<double>? onNeeds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final cover = ref.watch(eventCoverProvider(eventId));
    const plan = MotionPlan.fade;
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: Semantics(
            image: true,
            label: strings.eventCoverTitle,
            child: CardOpenPicture(
              child: EventCoverPicture(eventId: eventId, own: true),
            ),
          ),
        ),
        KeptSwitcher(
          duration: plan.duration,
          switchInCurve: plan.curve,
          switchOutCurve: plan.curve,
          layoutBuilder: (current, previous) =>
              Stack(fit: StackFit.expand, children: [...previous, ?current]),
          child: cover.failed
              ? _Failed(
                  key: const ValueKey(PhotoUploadStep.failed),
                  eventId: eventId,
                  cover: cover,
                  onNeeds: onNeeds,
                )
              : cover.uploading
              ? _Uploading(
                  key: const ValueKey(PhotoUploadStep.uploading),
                  step: cover.step!,
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// The ring in the picture's bottom corner while it goes up, on the scrim
/// laid on twice, as a photo's tile has it.
class _Uploading extends StatelessWidget {
  const _Uploading({super.key, required this.step});

  final PhotoUploadStep step;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IgnorePointer(
      child: Align(
        alignment: AlignmentDirectional.bottomEnd,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space3,
          ),
          child: Semantics(
            container: true,
            liveRegion: true,
            label: AppLocalizations.of(context).eventCoverUploading,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color.alphaBlend(c.scrim, c.scrim),
                shape: BoxShape.circle,
              ),
              child: SizedBox.fromSize(
                size: const Size.square(AppSizes.tapMin),
                child: Center(
                  child: PhotoRing(
                    filled: switch (step) {
                      PhotoUploadStep.waiting || PhotoUploadStep.failed => 0,
                      PhotoUploadStep.shrinking =>
                        EventPagesAmounts.ringShrinking,
                      PhotoUploadStep.uploading =>
                        EventPagesAmounts.ringUploading,
                    },
                    ink: c.onPlum,
                    across: PhotoAmounts.uploadRing,
                    stroke: PhotoAmounts.uploadRingStroke,
                    rest: PhotoAmounts.uploadRingRest,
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

/// "The cover didn't upload", over the picture dimmed, with Try again; or
/// Remove where trying again can't help. At large text the button goes
/// under the words, and the picture grows to hold them ([onNeeds]).
class _Failed extends ConsumerStatefulWidget {
  const _Failed({
    super.key,
    required this.eventId,
    required this.cover,
    required this.onNeeds,
  });

  final String eventId;
  final EventCover cover;
  final ValueChanged<double>? onNeeds;

  @override
  ConsumerState<_Failed> createState() => _FailedState();
}

class _FailedState extends ConsumerState<_Failed> {
  @override
  void dispose() {
    widget.onNeeds?.call(0);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cover = widget.cover;
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final again = canTryAgain(cover.failure);
    final uploads = ref.read(photoUploadsProvider.notifier);
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(child: ColoredBox(color: c.scrim)),
        Align(
          alignment: Alignment.bottomCenter,
          child: MeasuredHeight(
            onHeight: (height) => widget.onNeeds?.call(height),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.space4),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSizes.contentMax,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(AppRadii.radiusMd),
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSpacing.space4,
                      AppSpacing.space2,
                      AppSpacing.space2,
                      AppSpacing.space2,
                    ),
                    child: TextAndEnd(
                      text: Semantics(
                        container: true,
                        liveRegion: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              strings.eventCoverUploadFailed,
                              style: AppTextStyles.calloutStrong.copyWith(
                                color: c.text,
                              ),
                            ),
                            Text(
                              strings.eventCoverUploadFailedNote,
                              style: AppTextStyles.footnote.copyWith(
                                color: c.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      end: AppButton(
                        label: again
                            ? strings.eventCoverTryAgain
                            : strings.photosEventRemoveFailed,
                        icon: again ? AppIcons.retry : null,
                        size: AppButtonSize.small,
                        tone: AppButtonTone.secondary,
                        onPressed: () => again
                            ? uploads.retry(cover.uploadKey!)
                            : uploads.giveUpCover(widget.eventId),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
