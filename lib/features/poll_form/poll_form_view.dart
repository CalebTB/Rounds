import 'package:material_ui/material_ui.dart';

import '../../core/config/event_limits.dart';
import '../../core/config/poll_limits.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../event_form/event_form_words.dart';
import 'offered_days.dart';
import 'poll_form.dart';
import 'poll_from_message.dart';

/// Start a poll's one form (MvpPollNew, MvpPollNewEmpty): the name, the
/// days to offer, the Time row, where and the note to guests, spaced as
/// the boards space them. The screen's `PinnedActionBody` scrolls it.
///
/// The page doesn't redraw it as the form changes: the days, the Time
/// row and Where each redraw on their own, and the text fields follow
/// their own text.
///
/// The Time row says "The same for every day." under its title, and once
/// a time is set an × takes its chevron's place and clears it, as Create
/// event's does (Sprint 2, decision 10).
class PollFormView extends StatelessWidget {
  const PollFormView({
    super.key,
    required this.form,
    required this.pollLimits,
    required this.eventLimits,
    required this.nameFocus,
    required this.noteFocus,
    required this.onNameNext,
    required this.onAddDay,
    required this.onOpenTime,
    required this.onOpenWhere,
    this.daysKey,
    this.addKey,
    this.timeRowKey,
    this.fromMessage,
  });

  final PollForm form;
  final PollLimits pollLimits;

  /// The longest name, place, address and note, or null while they load:
  /// each field then takes any length and the server has the last word.
  final EventLimits? eventLimits;
  final FocusNode nameFocus;
  final FocusNode noteFocus;

  /// The name's next key.
  final VoidCallback onNameNext;
  final VoidCallback onAddDay;
  final VoidCallback onOpenTime;
  final VoidCallback onOpenWhere;

  /// On the days' card, the Add tile and the Time row, which an iPhone
  /// wheel opens from and keeps above itself.
  final Key? daysKey;
  final Key? addKey;
  final Key? timeRowKey;

  /// The chat message it was opened from (V2PollFromChat), or null: its
  /// banner goes first, and a line goes under the days.
  final PollFromMessage? fromMessage;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (fromMessage case final message?)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space3),
            child: FromMessageBanner(
              text: message.text,
              authorName: message.authorName,
            ),
          ),
        AppTextField(
          label: strings.eventFormNameLabel,
          controller: form.title,
          focusNode: nameFocus,
          // A name read from a message is filled in: the days are what's
          // left.
          autofocus: fromMessage?.name == null,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.sentences,
          maxLength: eventLimits?.title,
          valueMovesLayout: false,
          onEditingComplete: onNameNext,
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space5),
          child: ListenableBuilder(
            listenable: form,
            builder: (context, _) => OfferedDays(
              cardKey: daysKey,
              addKey: addKey,
              days: form.days,
              onRemove: form.removeDay,
              onAdd: form.canAddDay(pollLimits) ? onAddDay : null,
            ),
          ),
        ),
        if (fromMessage case final message?)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space1,
              AppSpacing.space2,
              AppSpacing.space1,
              0,
            ),
            child: Text(
              message.days.isEmpty
                  ? strings.pollFormNoDaysFromMessage(pollLimits.minDays)
                  : strings.pollFormDaysFromMessage,
              style: AppTextStyles.footnote.copyWith(
                color: context.colors.textMuted,
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space4),
          child: ListenableBuilder(
            listenable: form,
            builder: (context, _) =>
                _TimeGroup(form: form, rowKey: timeRowKey, onOpen: onOpenTime),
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
            maxLength: eventLimits?.note,
            valueMovesLayout: false,
          ),
        ),
      ],
    );
  }
}

/// The Time row in a group of its own: "Time" over "The same for every
/// day.", and the time or "Add a time" at its end.
class _TimeGroup extends StatelessWidget {
  const _TimeGroup({
    required this.form,
    required this.rowKey,
    required this.onOpen,
  });

  final PollForm form;
  final Key? rowKey;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final time = form.time;
    return AppListGroup(
      children: [
        AppListRow(
          key: rowKey,
          kind: AppListRowKind.setting,
          title: strings.eventFormTimeLabel,
          subtitle: strings.pollFormTimeNote,
          trailing: AppRowValue(
            time == null
                ? strings.eventFormAddATime
                : eventTimeWords(
                    strings,
                    time,
                    twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
                  ),
          ),
          onTap: onOpen,
          inPlaceOfChevron: time == null
              ? null
              : AppRowClear(
                  semanticLabel: strings.eventFormClearTime,
                  onTap: form.clearTime,
                ),
        ),
      ],
    );
  }
}
