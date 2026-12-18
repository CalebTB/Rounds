import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_mention_draft.dart';
import 'chat_mention_list.dart';
import 'chat_people.dart';
import 'chat_reply_bar.dart';
import 'chat_send_button.dart';

/// The message box at the bottom, above the keyboard (MvpChat): the box,
/// `surface` with an `outline` edge, `radius-lg`, at least `tap-min` tall,
/// "Message" in `text-subtle` while empty, and Send beside it, both
/// `space-2` above the home indicator.
///
/// It takes the phone's own keyboard, its return key starting a new line.
/// The box grows with what is typed to `ComponentAmounts.chatBoxMaxLines`
/// lines, and never past [maxBoxHeight], then scrolls. Send is off until
/// something that isn't only spaces is typed, and while it is longer than
/// [maxLength] characters as the server counts them, when the field's
/// error says so (Motion 15). Sending empties the box and keeps the
/// keyboard up.
///
/// While a reply is being written ([replyTo]) the reply bar sits over the
/// box (V2ChatReplying), growing in as Motion 40 draws it, and the
/// keyboard comes up; its X ([onStopReply]) takes the reply away and keeps
/// what was typed. Given less room than they need, as the chat gives it at
/// most `ChatReplyAmounts.composerMaxShare` of the screen, the @ list and
/// the reply bar scroll and the box keeps its room.
///
/// Typing @ lifts the chat's [people] whose name starts with what follows
/// it over the box (V2ChatMention), and nothing when none do. Picking one
/// puts their name in, and a message sent with that @name in it carries
/// their id ([onSend]'s mentions).
class ChatComposer extends StatefulWidget {
  const ChatComposer({
    super.key,
    required this.maxLength,
    required this.maxBoxHeight,
    required this.onSend,
    this.replyTo,
    this.onStopReply,
    this.people = const [],
    this.leading,
    this.startWith,
  });

  /// The most characters a message takes, or null while it isn't known,
  /// when the server has the last word.
  final int? maxLength;
  final double maxBoxHeight;

  /// Sends what was typed, with the ids of the people it mentions.
  final void Function(String body, List<String> mentions) onSend;

  /// The message the reply answers, or null when it isn't a reply.
  final ChatReplyTarget? replyTo;
  final VoidCallback? onStopReply;

  /// Everyone the @ list can offer.
  final List<ChatPerson> people;

  /// Before the box: the + that opens the Add menu (Chat piece 2,
  /// V2ChatAddMenu), or null for none.
  final Widget? leading;

  /// Words the box starts with, unsent, as Say thanks leaves them at the
  /// end of a birthday card (bday-1, `ChatDraftOffers`); null starts empty.
  final String? startWith;

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  /// The people picked from the @ list since the last send.
  final _picked = <ChatPerson>[];

  /// The reply bar's last message, kept while the bar folds away.
  ChatReplyTarget? _shownReply;

  @override
  void initState() {
    super.initState();
    _text.text = widget.startWith ?? '';
    _text.addListener(_changed);
    _shownReply = widget.replyTo;
  }

  @override
  void didUpdateWidget(ChatComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reply = widget.replyTo;
    if (reply != null && reply != oldWidget.replyTo) {
      _shownReply = reply;
      _focus.requestFocus();
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  bool get _tooLong {
    final max = widget.maxLength;
    return max != null && _text.text.runes.length > max;
  }

  void _send() {
    final body = _text.text;
    final mentions = chatMentionIdsIn(body, _picked);
    _picked.clear();
    _text.clear();
    widget.onSend(body, mentions);
  }

  void _pick(ChatMentionQuery query, ChatPerson person) {
    _picked
      ..removeWhere((picked) => picked.id == person.id)
      ..add(person);
    _text.value = chatMentionPicked(_text.value, query, person);
  }

  /// The @ list over the box, or nothing while no @ is being typed or
  /// nobody matches it.
  Widget? _mentionList() {
    final query = chatMentionQueryOf(_text.value);
    if (query == null) return null;
    final matches = chatMentionMatches(widget.people, query);
    if (matches.isEmpty) return null;
    return ChatMentionList(
      people: matches,
      maxHeight: widget.maxBoxHeight,
      onPick: (person) => _pick(query, person),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final canSend = _text.text.trim().isNotEmpty && !_tooLong;
    final max = widget.maxLength;
    final box = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _focus.requestFocus,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.radiusLg),
          border: Border.all(color: _tooLong ? c.danger : c.outline),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: AppSizes.tapMin,
            maxHeight: widget.maxBoxHeight,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.space2,
              horizontal: AppSpacing.space4,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: 1,
              heightFactor: 1,
              child: Material(
                type: MaterialType.transparency,
                child: TextField(
                  controller: _text,
                  focusNode: _focus,
                  minLines: 1,
                  maxLines: ComponentAmounts.chatBoxMaxLines,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  textCapitalization: TextCapitalization.sentences,
                  cursorColor: c.plum,
                  style: AppTextStyles.body.copyWith(color: c.text),
                  // "Message" is one word: beside the + at the largest
                  // text on a small phone it shrinks to fit rather than
                  // break inside itself (`OneWordFits`).
                  decoration: InputDecoration.collapsed(
                    hintText: null,
                    hint: OneWordFits(
                      words.chatComposerPlaceholder,
                      style: AppTextStyles.body.copyWith(color: c.textSubtle),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space4,
          AppSpacing.space2,
          AppSpacing.space4,
          AppSpacing.space2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // At the largest text on a small phone the @ list and the
            // reply bar give way to the box, and scroll in what is left.
            if (_mentionList() case final list?)
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.space2),
                  child: list,
                ),
              ),
            Flexible(
              child: Unfold(
                open: widget.replyTo != null,
                child: switch (_shownReply) {
                  null => const SizedBox.shrink(),
                  final reply => SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.space2),
                      child: ChatReplyBar(
                        target: reply,
                        onStop: widget.onStopReply ?? () {},
                      ),
                    ),
                  ),
                },
              ),
            ),
            FieldFeedback(
              errorText: _tooLong && max != null
                  ? words.chatMessageTooLong(max)
                  : null,
              shakeOnChange: false,
              box: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: AppSpacing.space2,
                children: [
                  ?widget.leading,
                  Expanded(child: box),
                  ChatSendButton(
                    onSend: canSend
                        ? () {
                            unawaited(HapticFeedback.lightImpact());
                            _send();
                          }
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
