import 'package:material_ui/material_ui.dart';

import '../../core/config/event_limits.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/list_row/list_group_position.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'event_form.dart';
import 'event_when_group.dart';

/// Create event's and Edit event's one form (MvpCreate, MvpEdit): on
/// Create, when there is a choice, Who's it for first ([who],
/// V2CircleCreate), `space-3` above the name; then the name, the day, time
/// and repeats with the cost per person under them (V2CostCreate,
/// money-1), where, the note to guests, and under "Add to this event" the
/// Event cover row ([cover], photos-2) and the Bring list and Secret Santa
/// switches, spaced as the boards space them. Edit ends with
/// the Cancel event row ([onCancelEvent], MvpEdit, MvpEditCancel; Sprint
/// 5, decision 9).
/// The screen's `PinnedActionBody` scrolls it, so it scrolls instead of
/// clipping at large text sizes and under the keyboard.
///
/// The page doesn't redraw it as the form changes: the Date and Time
/// rows, Where and the switch each redraw on their own, and the text
/// fields follow their own text.
class EventFormView extends StatelessWidget {
  const EventFormView({
    super.key,
    required this.form,
    required this.limits,
    required this.nameFocus,
    required this.noteFocus,
    required this.nameKeyboardFirst,
    required this.onNameNext,
    required this.onOpenDay,
    required this.onOpenTime,
    required this.onOpenWhere,
    required this.onOpenRepeats,
    this.onOpenCost,
    this.onCancelEvent,
    this.cover,
    this.who,
    this.banner,
    this.whenKey,
    this.dayRowKey,
    this.timeRowKey,
  });

  final EventForm form;

  /// The longest name, place, address and note, or null while they load:
  /// each field then takes any length and the server has the last word.
  final EventLimits? limits;
  final FocusNode nameFocus;
  final FocusNode noteFocus;

  /// Create opens with the keyboard on the name, as MvpCreateEmpty rings
  /// it; Edit opens with none.
  final bool nameKeyboardFirst;

  /// The name's next key: on to the day.
  final VoidCallback onNameNext;
  final VoidCallback onOpenDay;
  final VoidCallback onOpenTime;
  final VoidCallback onOpenWhere;
  final VoidCallback onOpenRepeats;

  /// Opens the Cost per person sheet, or null for a form with no such row.
  final VoidCallback? onOpenCost;

  /// Edit only: asks, then cancels the event.
  final VoidCallback? onCancelEvent;

  /// The Event cover row (V2CreateCover), or null for a one-off's Edit: a
  /// one-off has no cover. On Create it folds away while Who's it for is
  /// just a guest list.
  final Widget? cover;

  /// Create only, with circles to pick from: the Who's it for field.
  final Widget? who;

  /// Over everything, as Make it an event's banner (V2CreateFromHeadcount).
  final Widget? banner;

  /// On the Date and Time rows together and on each, which the iPhone
  /// wheels keep above them as they fill them in.
  final Key? whenKey;
  final Key? dayRowKey;
  final Key? timeRowKey;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (banner case final banner?)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space3),
            child: banner,
          ),
        if (who case final who?)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space3),
            child: who,
          ),
        AppTextField(
          label: strings.eventFormNameLabel,
          controller: form.title,
          focusNode: nameFocus,
          autofocus: nameKeyboardFirst,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.sentences,
          maxLength: limits?.title,
          valueMovesLayout: false,
          onEditingComplete: onNameNext,
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space4),
          child: ListenableBuilder(
            listenable: form,
            builder: (context, _) => EventWhenGroup(
              wheelRowsKey: whenKey,
              form: form,
              onOpenDay: onOpenDay,
              onOpenTime: onOpenTime,
              onOpenRepeats: onOpenRepeats,
              onOpenCost: onOpenCost,
              dayRowKey: dayRowKey,
              timeRowKey: timeRowKey,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space4),
          child: ListenableBuilder(
            listenable: Listenable.merge([form.placeName, form.address]),
            builder: (context, _) => AppSummaryField(
              label: strings.eventFormWhereLabel,
              title: form.placeShown,
              detail: form.addressShown,
              onTap: onOpenWhere,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space3),
          child: AppTextField(
            label: strings.eventFormNoteLabel,
            controller: form.note,
            focusNode: noteFocus,
            multiline: true,
            textCapitalization: TextCapitalization.sentences,
            maxLength: limits?.note,
            valueMovesLayout: false,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space5),
          child: AppListGroup(
            label: strings.eventFormAddHeading,
            children: [
              if (cover case final cover?)
                ListenableBuilder(
                  listenable: form,
                  builder: (context, row) =>
                      Unfold(open: !form.makesOneOff, child: row!),
                  child: cover,
                ),
              ListenableBuilder(
                listenable: form,
                builder: (context, _) => ListGroupPosition(
                  // No line over it while the cover's row is away.
                  isFirst: cover == null || form.makesOneOff,
                  child: AppListRow(
                    kind: AppListRowKind.setting,
                    title: strings.eventFormBringList,
                    subtitle: strings.eventFormBringListNote,
                    trailing: AppSwitch(
                      value: form.bringList,
                      onChanged: form.switchBringList,
                      semanticLabel: strings.eventFormBringList,
                    ),
                  ),
                ),
              ),
              AppListRow(
                kind: AppListRowKind.setting,
                title: strings.eventFormSecretSanta,
                subtitle: strings.eventFormSecretSantaNote,
                trailing: ListenableBuilder(
                  listenable: form,
                  builder: (context, _) => AppSwitch(
                    value: form.secretSanta,
                    onChanged: form.switchSecretSanta,
                    semanticLabel: strings.eventFormSecretSanta,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (onCancelEvent case final cancel?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space3),
            child: AppListGroup(
              children: [
                AppListRow(
                  kind: AppListRowKind.setting,
                  destructive: true,
                  title: strings.eventCancel,
                  onTap: cancel,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
