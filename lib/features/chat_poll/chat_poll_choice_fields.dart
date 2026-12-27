import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/text_field/max_code_points.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// One choice being typed on New poll: its own field and focus, kept by
/// [key] while others are added or removed above it.
typedef ChatPollChoiceDraft = ({
  Key key,
  TextEditingController controller,
  FocusNode focus,
});

/// New poll's choices (V2PollAsk): one `surface` group with the `outline`
/// edge and `radius-lg`, a `border` hairline between rows. Each row is at
/// least `row-min` tall, its field in `body` with an X that removes it
/// ([onRemove], null while only two are left), and the last row is "Add a
/// choice" in `coral-ink` ([onAdd], null once there are as many as a poll
/// takes).
///
/// A choice added after the sheet opened unfolds above "Add a choice",
/// with its line (Motion 75 · Longer polls: "the new row opens above
/// Add"; the shared `Unfold`, which crossfades with Reduce Motion on).
/// One taken away goes at once, as before.
class ChatPollChoiceFields extends StatefulWidget {
  const ChatPollChoiceFields({
    super.key,
    required this.choices,
    required this.maxLength,
    required this.onRemove,
    required this.onAdd,
    required this.onChanged,
  });

  final List<ChatPollChoiceDraft> choices;

  /// A choice's most characters, or null while that isn't known.
  final int? maxLength;
  final ValueChanged<int>? onRemove;
  final VoidCallback? onAdd;
  final VoidCallback onChanged;

  @override
  State<ChatPollChoiceFields> createState() => _ChatPollChoiceFieldsState();
}

class _ChatPollChoiceFieldsState extends State<ChatPollChoiceFields> {
  /// The choices the sheet opened with, which are simply there.
  late final Set<Key> _first = {
    for (final choice in widget.choices) choice.key,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final choices = widget.choices;
    final line = Divider(height: 0, color: c.border);
    Widget row(int i) => _ChoiceRow(
      key: choices[i].key,
      draft: choices[i],
      maxLength: widget.maxLength,
      onRemove: widget.onRemove == null ? null : () => widget.onRemove!(i),
      onChanged: widget.onChanged,
    );
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusLg),
        border: Border.all(color: c.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < choices.length; i++) ...[
            // A new row's line stays outside its unfold, which would clip
            // it: until the row opens it lies on the next line.
            if (i > 0) line,
            if (_first.contains(choices[i].key))
              row(i)
            else
              _Opens(key: ObjectKey(choices[i].key), child: row(i)),
          ],
          if (widget.onAdd case final add?) ...[line, _AddRow(onTap: add)],
        ],
      ),
    );
  }
}

/// A row that opens as it arrives.
class _Opens extends StatefulWidget {
  const _Opens({super.key, required this.child});

  final Widget child;

  @override
  State<_Opens> createState() => _OpensState();
}

class _OpensState extends State<_Opens> {
  bool _open = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _open = true);
    });
  }

  @override
  Widget build(BuildContext context) =>
      Unfold(open: _open, child: widget.child);
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    super.key,
    required this.draft,
    required this.maxLength,
    required this.onRemove,
    required this.onChanged,
  });

  final ChatPollChoiceDraft draft;
  final int? maxLength;
  final VoidCallback? onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final max = maxLength;
    final label = draft.controller.text.trim();
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.space4,
          end: AppSpacing.space2,
        ),
        child: Row(
          spacing: AppSpacing.space2,
          children: [
            Expanded(
              child: TextField(
                controller: draft.controller,
                focusNode: draft.focus,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [
                  FilteringTextInputFormatter.singleLineFormatter,
                  if (max != null) MaxCodePointsFormatter(max),
                ],
                onChanged: (_) => onChanged(),
                cursorColor: c.plum,
                style: AppTextStyles.body.copyWith(color: c.text),
                decoration: InputDecoration.collapsed(
                  hintText: words.chatPollChoiceHint,
                  hintStyle: AppTextStyles.body.copyWith(color: c.textSubtle),
                ),
              ),
            ),
            if (onRemove case final remove?)
              Semantics(
                button: true,
                label: label.isEmpty
                    ? words.chatPollRemoveEmpty
                    : words.chatPollRemove(label),
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: remove,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: AppSizes.tapMin,
                      minHeight: AppSizes.tapMin,
                    ),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: AppIcon(
                        AppIcons.close,
                        color: c.textSubtle,
                        size: ChatCardAmounts.pollRemoveIcon,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Add a choice", with its +, in `coral-ink`.
class _AddRow extends StatelessWidget {
  const _AddRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
            child: Row(
              spacing: AppSpacing.space2,
              children: [
                AppIcon(
                  AppIcons.plus,
                  color: c.coralInk,
                  size: ChatCardAmounts.pollAddIcon,
                ),
                Flexible(
                  child: Text(
                    AppLocalizations.of(context).chatPollAddChoice,
                    style: AppTextStyles.body.copyWith(color: c.coralInk),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
