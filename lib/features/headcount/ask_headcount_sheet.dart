import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/config/limits_providers.dart';
import '../../core/ids/id_maker_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_message.dart';
import '../event_form/event_form_words.dart';
import 'headcount_failure.dart';
import 'headcount_providers.dart';

/// Ask who's free (V2HeadcountAsk; Chat piece 2, Builds 11): the
/// Question field with the keyboard up, an optional Day picked on the
/// phone's own date picker, "Everyone in The Usuals can answer In, Maybe
/// or Out.", and Ask. Opened from the crew chat's Add menu, and from the
/// empty crew chat's Ask who's free.
///
/// Ask is off until there is a question. It sends and stays, working,
/// until the card is made; then the sheet closes with the card's message,
/// for the chat to show it (Motion 42's unfold). A question the server
/// refuses, or one that didn't reach it, says so under the field and the
/// sheet stays. The same client id is sent again on a retry, so a retry
/// never asks twice.
///
/// Completes with the card's message, or null when the sheet was closed
/// first.
Future<ChatMessage?> showAskHeadcountSheet(
  BuildContext context, {
  required String groupId,
  required String groupName,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<ChatMessage>(
    context: context,
    title: strings.crewChatAskWhosFree,
    onBg: true,
    builder: (_) => AskHeadcountSheet(groupId: groupId, groupName: groupName),
  );
}

/// The sheet's field, its Day row, its note and Ask.
class AskHeadcountSheet extends ConsumerStatefulWidget {
  const AskHeadcountSheet({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  final String groupId;
  final String groupName;

  @override
  ConsumerState<AskHeadcountSheet> createState() => _AskHeadcountSheetState();
}

class _AskHeadcountSheetState extends ConsumerState<AskHeadcountSheet> {
  final _question = TextEditingController();
  late final String _clientId = ref.read(idMakerProvider).newId();
  CalendarDay? _day;
  String? _error;
  int _tries = 0;
  bool _asking = false;

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  bool get _canAsk => _question.text.trim().isNotEmpty;

  CalendarDay get _today => PhoneToday.of(
    ref.read(clockProvider),
    ref.read(phoneTimeZoneProvider),
  ).day;

  Future<void> _pickDay() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await pickEventDay(
      context,
      day: _day?.toDateTime(),
      today: _today.toDateTime(),
      onChanged: (picked) {
        if (mounted) setState(() => _day = CalendarDay.of(picked));
      },
    );
  }

  Future<void> _ask() async {
    if (_asking || !_canAsk) return;
    final strings = AppLocalizations.of(context);
    setState(() => _asking = true);
    try {
      final card = await ref
          .read(headcountRepositoryProvider)
          .ask(
            groupId: widget.groupId,
            clientId: _clientId,
            question: _question.text.trim(),
            day: _day,
          );
      if (mounted) Navigator.of(context).pop(card);
    } on HeadcountFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _asking = false;
        _error = failure.problem == HeadcountProblem.refused
            ? strings.headcountAskRefused
            : strings.headcountAskFailed;
        _tries++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final c = context.colors;
    final max = ref.watch(eventLimitsProvider).value?.title;
    final day = _day;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space3,
      children: [
        AppTextField(
          label: strings.headcountQuestionLabel,
          controller: _question,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          maxLength: max,
          valueMovesLayout: false,
          errorText: _error,
          errorCount: _tries,
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _ask(),
        ),
        AppListGroup(
          children: [
            AppListRow(
              kind: AppListRowKind.setting,
              title: strings.headcountDayLabel,
              subtitle: strings.headcountDayOptional,
              trailing: AppRowValue(
                day == null
                    ? strings.headcountDayAdd
                    : eventDayWords(strings, day, thisYear: _today.year),
              ),
              onTap: _asking ? null : _pickDay,
              inPlaceOfChevron: day == null
                  ? null
                  : AppRowClear(
                      semanticLabel: strings.headcountDayClear,
                      onTap: () => setState(() => _day = null),
                    ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
          child: Text(
            strings.headcountAskNote(widget.groupName),
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ),
        AppButton(
          label: strings.headcountAsk,
          loadingLabel: strings.headcountAsking,
          loading: _asking,
          onPressed: _canAsk ? _ask : null,
        ),
      ],
    );
  }
}
