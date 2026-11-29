import 'package:material_ui/material_ui.dart';

import '../../core/config/event_limits.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'event_form.dart';
import 'event_when_group.dart';

/// Create event's and Edit event's one form (MvpCreate, MvpEdit): the
/// name, the day and time, where, the note to guests, and under "Add to
/// this event" the Secret Santa switch, spaced as the boards space them.
/// The screen's `PinnedActionBody` scrolls it, so it scrolls instead of
/// clipping at large text sizes and under the keyboard.
///
/// The page doesn't redraw it as the form changes: the Date and Time
/// rows, Where and the switch each redraw on their own, and the text
/// fields follow their own text.
///
/// Sprint 2's "Not yet" leaves off the boards' Repeats row, the Bring list
/// switch, and Edit's Cancel event.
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

  /// On the Date and Time group and its two rows, which the iPhone wheels
  /// keep above them as they fill them in.
  final Key? whenKey;
  final Key? dayRowKey;
  final Key? timeRowKey;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
              key: whenKey,
              form: form,
              onOpenDay: onOpenDay,
              onOpenTime: onOpenTime,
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
      ],
    );
  }
}
