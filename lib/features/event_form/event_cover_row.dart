import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/event_cover_amounts.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../photos/cover/event_cover_picture.dart';
import '../photos/cover/event_covers.dart';
import '../photos/data/photo_reads.dart';
import '../photos/data/photos_pass.dart';

/// The Event cover row, first under "Add to this event" (V2CreateCover,
/// V2CreateCovered): what a cover is for, with Add at its end, or once it
/// has one the picture at its start and Change.
///
/// Motion 62 · Choosing a cover: as the phone's picker closes the picture
/// pops into the row's start, from `EventCoverAmounts.popFrom` on
/// `easePop` in `durationFast`, while the words make room for it on
/// `easeSettle` in `durationBase` and Add fades to Change. Picking again
/// crossfades the picture in place. With Reduce Motion on the room is
/// there at once and the picture fades in.
class EventCoverRow extends StatelessWidget {
  const EventCoverRow({
    super.key,
    required this.picture,
    required this.picked,
    required this.onChoose,
  });

  /// Fills the box it is given. It is still asked for as it goes.
  final Widget picture;

  /// Whether there is one.
  final bool picked;

  /// Add or Change.
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        WidestWordFits(
          child: Text(
            strings.eventCoverTitle,
            style: AppTextStyles.body.copyWith(color: c.text),
          ),
        ),
        WidestWordFits(
          child: Text(
            strings.eventCoverRowNote,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ),
      ],
    );
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: EventCoverAmounts.rowHeight + AppSpacing.space4,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space2,
          ),
          child: Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [
              _MakesRoom(
                room: picked,
                child: TextAndEnd(
                  text: words,
                  end: KeptSwitcher(
                    duration: MotionPlan.fade.duration,
                    switchInCurve: MotionPlan.fade.curve,
                    switchOutCurve: MotionPlan.fade.curve,
                    layoutBuilder: _atEnd,
                    child: AppButton(
                      key: ValueKey(picked),
                      label: picked
                          ? strings.eventCoverChange
                          : strings.eventCoverAdd,
                      icon: picked ? null : AppIcons.plus,
                      size: AppButtonSize.small,
                      tone: AppButtonTone.secondary,
                      onPressed: onChoose,
                    ),
                  ),
                ),
              ),
              // Over the words while they make room.
              _Pops(shown: picked, picture: picture),
            ],
          ),
        ),
      ),
    );
  }

  /// The button going out isn't read, and keeps its end where it was.
  static Widget _atEnd(Widget? current, List<Widget> before) => Stack(
    alignment: AlignmentDirectional.centerEnd,
    children: [
      for (final one in before)
        KeyedSubtree(
          key: one.key,
          child: ExcludeSemantics(child: IgnorePointer(child: one)),
        ),
      ?current,
    ],
  );
}

/// The row's words and button, [room] for the picture before them opening
/// and closing.
class _MakesRoom extends StatelessWidget {
  const _MakesRoom({required this.room, required this.child});

  final bool room;
  final Widget child;

  @override
  Widget build(BuildContext context) => KeptTween<double>(
    tween: Tween(end: room ? 1 : 0),
    duration: ReduceMotion.isOn(context)
        ? Duration.zero
        : AppDurations.durationBase,
    curve: AppEasing.easeSettle,
    child: child,
    builder: (context, open, child) => Padding(
      padding: EdgeInsetsDirectional.only(
        start: (EventCoverAmounts.rowWidth + AppSpacing.space3) * open,
      ),
      child: child,
    ),
  );
}

/// The picture at the row's start, popping in, and back out once there is
/// none.
class _Pops extends StatelessWidget {
  const _Pops({required this.shown, required this.picture});

  final bool shown;
  final Widget picture;

  @override
  Widget build(BuildContext context) {
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easePop,
    );
    return KeptTween<double>(
      tween: Tween(end: shown ? 1 : 0),
      duration: plan.duration,
      curve: plan.curve,
      child: SizedBox(
        width: EventCoverAmounts.rowWidth,
        height: EventCoverAmounts.rowHeight,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.radiusSm),
          child: picture,
        ),
      ),
      builder: (context, at, child) => IgnorePointer(
        child: Opacity(
          opacity: at.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: plan.moves
                ? EventCoverAmounts.popFrom +
                      (1 - EventCoverAmounts.popFrom) * at
                : 1,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Edit event's Event cover row (V2EditCovered): the cover the event has
/// now, new on this phone or anyone's. What Change does shows at once, on
/// its own, whatever becomes of the rest of the form.
///
/// It reads beside it what [onChoose]'s menu asks first, whether the event
/// has photos to use, so the menu opens on the tap.
class EditedEventCoverRow extends ConsumerWidget {
  const EditedEventCoverRow({
    super.key,
    required this.eventId,
    required this.groupId,
    required this.onChoose,
  });

  final String eventId;
  final String groupId;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pass = ref.watch(photosPassProvider(groupId)).value;
    if (pass != null && pass.state != PhotosPassState.never) {
      ref.listen(eventPhotosProvider(eventId), (_, _) {});
    }
    return EventCoverRow(
      picture: EventCoverPicture(eventId: eventId, small: true),
      picked: ref.watch(
        eventCoverProvider(eventId).select((cover) => cover.onCards),
      ),
      onChoose: onChoose,
    );
  }
}
