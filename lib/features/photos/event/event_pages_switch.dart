import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/choice/choice_track.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../core/theme/event_pages_amounts.dart';
import 'event_pages_controller.dart';
import 'photo_ring.dart';

/// The switch between an event's two pages (V2EventDetails, V2PhotosAll):
/// the view switch's `fill` track and `raised` thumb, with "Details" and
/// "Photos", or "Photos · 24" once the event has photos.
///
/// Its thumb is wherever the pages are, live, while they turn (Motion 60);
/// each name takes the picked ink as the thumb passes half way, in
/// `durationFast`. A tap turns the pages. With Reduce Motion on the thumb
/// fades from one name to the other.
///
/// While photos are on their way from this phone, a small ring before
/// "Photos" fills with how many are up ([adding], 0 to 1;
/// V2PhotosUploadingEvent), so it shows from Details too.
class EventPagesSwitch extends StatelessWidget {
  const EventPagesSwitch({
    super.key,
    required this.controller,
    required this.photoCount,
    this.adding,
  });

  final EventPagesController controller;

  /// How many photos the event has; 0 leaves the number out.
  final int photoCount;

  /// How much of the photos being added are up, or null with none.
  final double? adding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final still = ReduceMotion.isOn(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.radioGroup,
      label: strings.photosEventPagesLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.fill,
          borderRadius: BorderRadius.circular(AppRadii.radiusSm),
        ),
        child: ValueListenableBuilder(
          valueListenable: controller.page,
          builder: (context, page, _) {
            final names = [
              _Name(
                label: strings.photosEventDetails,
                picked: page == EventPagesController.details,
                fills: still,
                onTap: () => controller.turnTo(
                  EventPagesController.details,
                  still: still,
                ),
              ),
              _Name(
                label: photoCount > 0
                    ? strings.photosEventPageCount(photoCount)
                    : strings.photosEventPage,
                picked: page == EventPagesController.photos,
                fills: still,
                adding: adding,
                onTap: () => controller.turnTo(
                  EventPagesController.photos,
                  still: still,
                ),
              ),
            ];
            return AnimatedBuilder(
              animation: controller,
              builder: (context, _) => ChoiceTrack(
                pillAt: controller.at,
                // With Reduce Motion on each name fades its own thumb.
                pillOpacity: still ? 0 : 1,
                pillScale: 1,
                pillColor: c.raised,
                pillRadius: AppRadii.radiusXs,
                pillShadows: context.shadows.shadowControl,
                padding: ComponentAmounts.viewSwitchInset,
                gap: 0,
                options: names,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// One of the switch's two names, as a view switch draws its options
/// (`ChoiceSegment`): `callout-strong`, `text` once picked and
/// `text-muted` until then, with the ring before it while photos upload.
class _Name extends StatelessWidget {
  const _Name({
    required this.label,
    required this.picked,
    required this.fills,
    required this.onTap,
    this.adding,
  });

  final String label;
  final bool picked;
  final bool fills;
  final VoidCallback onTap;
  final double? adding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final adding = this.adding;
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    final Widget face = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: ComponentAmounts.viewSwitchSegmentMin,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space2,
          vertical: AppSpacing.space1,
        ),
        child: Center(
          child: KeptTween<Color?>(
            tween: ColorTween(end: picked ? c.text : c.textMuted),
            duration: plan.duration,
            curve: plan.curve,
            builder: (context, ink, _) {
              final words = Text(
                label,
                textAlign: TextAlign.center,
                style: AppTextStyles.calloutStrong.copyWith(color: ink),
              );
              if (adding == null) return words;
              return Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space2,
                children: [
                  PhotoRing(
                    filled: adding,
                    ink: ink ?? c.textMuted,
                    across: EventPagesAmounts.switchRing,
                    stroke: EventPagesAmounts.switchRingStroke,
                    rest: EventPagesAmounts.switchRingRest,
                  ),
                  Flexible(child: words),
                ],
              );
            },
          ),
        ),
      ),
    );
    return Pressable(
      onTap: onTap,
      selected: picked,
      semanticLabel: adding == null
          ? null
          : '$label. ${strings.photosEventPageAdding}',
      child: fills
          ? KeptTween<Color?>(
              tween: ColorTween(
                end: picked ? c.raised : c.raised.withValues(alpha: 0),
              ),
              duration: plan.duration,
              curve: plan.curve,
              child: face,
              builder: (context, ground, face) => DecoratedBox(
                decoration: BoxDecoration(
                  color: ground,
                  borderRadius: BorderRadius.circular(AppRadii.radiusXs),
                ),
                child: face,
              ),
            )
          : face,
    );
  }
}
