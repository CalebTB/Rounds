import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/limits_providers.dart';
import '../../core/ids/id_maker_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_room.dart';
import 'chat_poll_choice_fields.dart';
import 'chat_poll_failure.dart';
import 'chat_poll_providers.dart';

/// The fewest choices a poll has (Builds 16: "2 to 6 choices"); the most
/// is `app_config`'s `poll_choices_max_count`.
const _fewestChoices = 2;

/// New poll (V2PollAsk; Chat piece 2, Builds 16): the Question field with
/// the keyboard up, the choices, two to start, with "Add a choice", "People
/// can pick more than one", "Everyone in this chat can vote, and change
/// their vote until you close it.", and Send poll. Opened from Poll in the
/// + menu of an event chat or a crew chat ([room]).
///
/// Send poll is off until there is a question and two choices. Empty
/// choices are left out. It sends and stays, working, until the poll is
/// made; then the sheet closes with the poll's id, for the chat to show
/// its card (Motion 42's unfold). What the server refuses, or what didn't
/// reach it, says so under the field and the sheet stays. The same client
/// id is sent again on a retry, so a retry never starts two polls.
///
/// Completes with the poll's id, or null when the sheet was closed first.
Future<String?> showChatPollSheet(
  BuildContext context, {
  required ChatRoom room,
}) => showAppSheet<String>(
  context: context,
  title: AppLocalizations.of(context).chatPollNew,
  onBg: true,
  builder: (_) => ChatPollSheet(room: room),
);

/// The sheet's question, choices, switch, note and Send poll.
class ChatPollSheet extends ConsumerStatefulWidget {
  const ChatPollSheet({super.key, required this.room});

  final ChatRoom room;

  @override
  ConsumerState<ChatPollSheet> createState() => _ChatPollSheetState();
}

class _ChatPollSheetState extends ConsumerState<ChatPollSheet> {
  final _question = TextEditingController();
  late final String _clientId = ref.read(idMakerProvider).newId();
  final _choices = <ChatPollChoiceDraft>[_draft(), _draft()];
  bool _many = false;
  String? _error;
  int _tries = 0;
  bool _sending = false;

  static ChatPollChoiceDraft _draft() => (
    key: UniqueKey(),
    controller: TextEditingController(),
    focus: FocusNode(),
  );

  @override
  void dispose() {
    _question.dispose();
    for (final choice in _choices) {
      choice.controller.dispose();
      choice.focus.dispose();
    }
    super.dispose();
  }

  List<String> get _filled => [
    for (final choice in _choices)
      if (choice.controller.text.trim() case final label when label.isNotEmpty)
        label,
  ];

  bool get _canSend =>
      _question.text.trim().isNotEmpty && _filled.length >= _fewestChoices;

  void _changed() => setState(() => _error = null);

  void _add() {
    final added = _draft();
    setState(() => _choices.add(added));
    added.focus.requestFocus();
  }

  void _remove(int index) {
    final gone = _choices[index];
    setState(() => _choices.removeAt(index));
    // Let go of it once the row has left the tree.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      gone.controller.dispose();
      gone.focus.dispose();
    });
  }

  Future<void> _send() async {
    if (_sending || !_canSend) return;
    final strings = AppLocalizations.of(context);
    setState(() => _sending = true);
    try {
      final pollId = await ref
          .read(chatPollRepositoryProvider)
          .start(
            room: widget.room,
            clientId: _clientId,
            question: _question.text.trim(),
            choices: _filled,
            many: _many,
          );
      if (mounted) Navigator.of(context).pop(pollId);
    } on ChatPollFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = switch (failure.problem) {
          ChatPollProblem.refused => strings.chatPollRefused,
          ChatPollProblem.badChoices => strings.chatPollBadChoices,
          ChatPollProblem.cancelled => strings.chatPollCancelled,
          _ => strings.chatPollFailed,
        };
        _tries++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final c = context.colors;
    final questionMax = ref.watch(eventLimitsProvider).value?.title;
    final limits = ref.watch(chatPollLimitsProvider).value;
    final most = limits?.choicesMaxCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space3,
      children: [
        AppTextField(
          label: strings.chatPollQuestionLabel,
          controller: _question,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          maxLength: questionMax,
          valueMovesLayout: false,
          errorText: _error,
          errorCount: _tries,
          onChanged: (_) => _changed(),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AppSpacing.space1,
            end: AppSpacing.space1,
            top: AppSpacing.space1,
          ),
          child: Semantics(
            header: true,
            child: Text(
              strings.chatPollChoices.toUpperCase(),
              style: AppTextStyles.overline.copyWith(color: c.textMuted),
            ),
          ),
        ),
        ChatPollChoiceFields(
          choices: _choices,
          maxLength: limits?.choiceMaxLength,
          onRemove: _sending || _choices.length <= _fewestChoices
              ? null
              : _remove,
          onAdd: _sending || (most != null && _choices.length >= most)
              ? null
              : _add,
          onChanged: _changed,
        ),
        AppListGroup(
          children: [
            AppListRow(
              kind: AppListRowKind.setting,
              title: strings.chatPollMany,
              trailing: AppSwitch(
                value: _many,
                semanticLabel: strings.chatPollMany,
                onChanged: _sending
                    ? null
                    : (many) => setState(() => _many = many),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
          child: Text(
            strings.chatPollNote,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ),
        AppButton(
          label: strings.chatPollSend,
          loadingLabel: strings.chatPollSending,
          loading: _sending,
          onPressed: _canSend ? _send : null,
        ),
      ],
    );
  }
}
