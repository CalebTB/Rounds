import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/group_limits_providers.dart';
import '../../core/config/limits_providers.dart';
import '../../core/ids/id_maker_provider.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_room.dart';
import '../events/events_providers.dart';
import 'chat_poll_choice_fields.dart';
import 'chat_poll_failure.dart';
import 'chat_poll_providers.dart';

/// The fewest choices a poll has (Builds 16: "2 to 6 choices"); the most
/// is the group's own (`group_limits`), or `app_config`'s
/// `poll_choices_max_count` for a chat with no group.
const _fewestChoices = 2;

/// New poll (V2PollAsk; Chat piece 2, Builds 16): the Question field with
/// the keyboard up, the choices, two to start, with "Add a choice", "People
/// can pick more than one", "Everyone in this chat can vote, and change
/// their vote until you close it.", and Send poll. Opened from Poll in the
/// + menu of an event chat or a crew chat ([room]).
///
/// The title and Send poll stay put and the rest scrolls between them
/// (V2PollAskEight), so a poll of twelve is sent without scrolling to its
/// end.
///
/// A poll takes as many choices as the chat's group has: 6, or 12 with
/// Rounds+ (limits-1, Builds 4; V2PollAskEight, V2PollAskTwelve). At that
/// many "Add a choice" just goes, and nothing says why. A new choice opens
/// above Add and the sheet keeps to it (Motion 75 · Longer polls). The
/// number follows the group's pass while the sheet is up; a one-off's
/// chat, with no group, keeps `app_config`'s.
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
  pinnedHeader: true,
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

  /// Runs out once a new choice has opened, to keep the sheet on it.
  Timer? _settle;

  /// Send poll keeps its state as it moves between its two places.
  final _sendKey = GlobalKey();

  /// Whether Send poll scrolls with the choices instead of staying under
  /// them.
  bool _flows = false;
  double? _sendHeight;
  double? _room;
  bool _checking = false;

  static ChatPollChoiceDraft _draft() => (
    key: UniqueKey(),
    controller: TextEditingController(),
    focus: FocusNode(),
  );

  @override
  void dispose() {
    _settle?.cancel();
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
    // Once its row has opened, the sheet keeps to it: the last choice
    // stays above the keyboard.
    _settle?.cancel();
    _settle = Timer(AppDurations.durationBase, () {
      final row = added.focus.context;
      if (row == null || !row.mounted) return;
      final plan = ReduceMotion.plan(
        row,
        duration: AppDurations.durationFast,
        curve: AppEasing.easeSettle,
      );
      unawaited(
        Scrollable.ensureVisible(
          row,
          duration: plan.moves ? plan.duration : Duration.zero,
          curve: plan.curve,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ),
      );
    });
  }

  /// Once this frame is done, puts Send poll where its height and the
  /// room let it be, by the rule every pinned button has
  /// (PinnedActionBody): past its share of the room, as at the largest
  /// text on a small phone with the keyboard up, it scrolls with the
  /// choices so the fields keep theirs.
  void _check() {
    if (_checking) return;
    _checking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checking = false;
      final send = _sendHeight;
      final room = _room;
      if (!mounted || send == null || room == null) return;
      final flows = send > room * ComponentAmounts.pinnedActionMaxShare;
      if (flows != _flows) setState(() => _flows = flows);
    });
  }

  void _measured(double height) {
    if (height == _sendHeight) return;
    _sendHeight = height;
    _check();
  }

  /// The group whose limits this chat's polls have: a crew chat's own, an
  /// event chat's event's, and none for a one-off's chat.
  String? get _groupId => switch (widget.room) {
    GroupChatRoom(:final groupId) => groupId,
    EventChatRoom(:final eventId) =>
      ref.watch(eventDetailProvider(eventId)).value?.event.groupId,
  };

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
    final groupId = _groupId;
    final most =
        (groupId == null ? null : ref.watch(groupLimitsProvider(groupId)).value)
            ?.pollChoicesMaxCount ??
        limits?.choicesMaxCount;
    final fields = Column(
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
      ],
    );
    final send = MeasuredHeight(
      key: _sendKey,
      onHeight: _measured,
      child: AppButton(
        label: strings.chatPollSend,
        loadingLabel: strings.chatPollSending,
        loading: _sending,
        onPressed: _canSend ? _send : null,
      ),
    );
    final sheet = LayoutBuilder(
      builder: (context, box) {
        if (box.maxHeight != _room) {
          _room = box.maxHeight;
          _check();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                // Clamping, so a sheet whose choices fit can be dragged
                // down from anywhere.
                physics: const ClampingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.space3,
                  children: [fields, if (_flows) send],
                ),
              ),
            ),
            if (!_flows)
              // A button that has grown past its share keeps no more than
              // that for the one frame before it moves into the scroll.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight:
                      box.maxHeight * ComponentAmounts.pinnedActionMaxShare,
                ),
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space3),
                  child: send,
                ),
              ),
          ],
        );
      },
    );
    if (groupId == null) return sheet;
    return WhileShown(listen: liveGroupLimitsProvider(groupId), child: sheet);
  }
}
