import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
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
class ChatComposer extends StatefulWidget {
  const ChatComposer({
    super.key,
    required this.maxLength,
    required this.maxBoxHeight,
    required this.onSend,
  });

  /// The most characters a message takes, or null while it isn't known,
  /// when the server has the last word.
  final int? maxLength;
  final double maxBoxHeight;
  final ValueChanged<String> onSend;

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _text.addListener(_changed);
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
    _text.clear();
    widget.onSend(body);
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
                  decoration: InputDecoration.collapsed(
                    hintText: words.chatComposerPlaceholder,
                    hintStyle: AppTextStyles.body.copyWith(color: c.textSubtle),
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
        child: FieldFeedback(
          errorText: _tooLong && max != null
              ? words.chatMessageTooLong(max)
              : null,
          shakeOnChange: false,
          box: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: AppSpacing.space2,
            children: [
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
      ),
    );
  }
}
