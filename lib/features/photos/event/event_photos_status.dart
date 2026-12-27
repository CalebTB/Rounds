import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/event_photo_failure.dart';
import '../../../core/theme/event_pages_amounts.dart';
import 'event_photo_adding.dart';

/// The card over the photos that says what this phone's photos are doing
/// (V2PhotosUploading, V2PhotosOffline, V2PhotosFailed, V2PhotosFull), or
/// nothing when there is nothing to say. One at a time, the one that
/// matters now:
///
/// - offline with photos waiting: "You're offline", on `sunny-tint`;
/// - photos on their way: "Adding 8 photos", how many are done, that the
///   person can leave, and a bar that fills with them;
/// - photos that failed: how many, that only this person sees them, and
///   Try again for all (Motion 54). When none of them can ever go, why,
///   and Remove instead;
/// - the event full: that it holds no more.
class EventPhotosStatus extends StatelessWidget {
  const EventPhotosStatus({
    super.key,
    required this.adding,
    required this.online,
    required this.full,
    required this.onTryAgain,
    required this.onRemoveRefused,
  });

  final EventPhotoAdding adding;
  final bool online;

  /// Whether the event holds as many photos as it can, and this person
  /// could otherwise add more.
  final bool full;
  final VoidCallback onTryAgain;
  final VoidCallback onRemoveRefused;

  /// Whether there is a card to show.
  static bool shows({required EventPhotoAdding adding, required bool full}) =>
      adding.uploads.isNotEmpty || full;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final going = adding.going.length;
    final failed = adding.failed.toList();
    if (going > 0 && !online) {
      return _Card(
        ground: c.sunnyTint,
        ink: c.sunnyInk,
        icon: AppIcons.offline,
        title: strings.photosEventOfflineTitle,
        note: strings.photosEventOfflineNote(going),
      );
    }
    if (going > 0) {
      return _Card(
        ground: c.surface,
        outline: c.outline,
        ink: c.text,
        noteInk: c.textMuted,
        title: strings.photosEventAdding(adding.total),
        note: strings.photosEventAddingDone(adding.done),
        bar: adding.total == 0 ? 0 : adding.done / adding.total,
      );
    }
    if (failed.isNotEmpty) {
      final again = failed.any((upload) => canTryAgain(upload.failure));
      if (again) {
        return _Card(
          ground: c.coralTint,
          ink: c.coralInk,
          icon: AppIcons.alert,
          title: strings.photosEventFailed(failed.length),
          note: strings.photosEventFailedNote(failed.length),
          actionLabel: strings.photosEventTryAgain,
          onAction: onTryAgain,
        );
      }
      return _Card(
        ground: c.coralTint,
        ink: c.coralInk,
        icon: AppIcons.alert,
        title: strings.photosEventCantAdd(failed.length),
        note: switch (failed.first.failure) {
          EventPhotoFailureKind.full => strings.photosEventCantAddFull,
          EventPhotoFailureKind.needsPlus => strings.photosEventCantAddEnded,
          EventPhotoFailureKind.cancelled =>
            strings.photosEventCantAddCancelled,
          _ => strings.photosEventCantAddOther,
        },
        actionLabel: strings.photosEventRemoveFailed,
        onAction: onRemoveRefused,
      );
    }
    if (full) {
      return _Card(
        ground: c.sunnyTint,
        ink: c.sunnyInk,
        icon: AppIcons.photo,
        title: strings.photosEventFullTitle,
        note: strings.photosEventFullNote(EventPagesAmounts.eventHolds),
      );
    }
    return const SizedBox.shrink();
  }
}

/// A status card: `radius-md`, its picture, a `callout-strong` line over
/// a `footnote` one, and at the end its one action; under them the bar,
/// when it has one.
class _Card extends StatelessWidget {
  const _Card({
    required this.ground,
    required this.ink,
    required this.title,
    required this.note,
    this.noteInk,
    this.outline,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.bar,
  });

  final Color ground;
  final Color ink;
  final Color? noteInk;
  final Color? outline;
  final AppIcons? icon;
  final String title;
  final String note;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// How full the bar is, from 0 to 1; null for no bar.
  final double? bar;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final icon = this.icon;
    final outline = this.outline;
    final action = actionLabel;
    final bar = this.bar;
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ground,
          border: outline == null ? null : Border.all(color: outline),
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space3,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space2,
            children: [
              // The action drops under the words once they need the room.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.space3,
                runSpacing: AppSpacing.space2,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.space3,
                    children: [
                      if (icon != null)
                        AppIcon(
                          icon,
                          size: EventPagesAmounts.statusIcon,
                          color: ink,
                        ),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              style: AppTextStyles.calloutStrong.copyWith(
                                color: ink,
                              ),
                            ),
                            Text(
                              note,
                              style: AppTextStyles.footnote.copyWith(
                                color: noteInk ?? ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (action != null)
                    AppButton(
                      label: action,
                      size: AppButtonSize.small,
                      tone: AppButtonTone.surface,
                      onPressed: onAction,
                    ),
                ],
              ),
              if (bar != null)
                ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.radiusPill),
                    child: ColoredBox(
                      color: c.fill,
                      child: KeptTween<double>(
                        tween: Tween(
                          end: bar.clamp(EventPagesAmounts.barLeast, 1.0),
                        ),
                        duration: AppDurations.durationFast,
                        curve: AppEasing.easeSettle,
                        builder: (context, filled, _) => FractionallySizedBox(
                          alignment: AlignmentDirectional.centerStart,
                          widthFactor: filled,
                          child: ColoredBox(
                            color: c.plum,
                            child: const SizedBox(height: AppSpacing.space1),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
