import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/limits_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../bring/state/bring_controller.dart';
import '../bring/state/bring_providers.dart';
import '../events/events_providers.dart';
import 'chat_plan_failure.dart';
import 'chat_plan_providers.dart';
import 'plan_item_words.dart';
import 'plan_source.dart';

/// Add to bring list, filled in from a chat message (V2BringFromChat;
/// Chat piece 4, Builds 3). Under the sheet's title and its "From your
/// message …" line: What's needed, filled in with what the message brings
/// ([item]), then:
///
/// - on your own message, I'm bringing it, on, or off with "You're
///   bringing rolls. Turn this on to swap." when you already bring
///   something, since one each still holds;
/// - on a friend's, a note that it goes on the list as open.
///
/// Then Add chips, and under it the event's name. Add makes the item, and
/// with the switch on claims it, giving up your current claim, in one call
/// (`bring_from_message`), which writes the chat's grey line too. The sheet
/// then closes with true. A problem says so under the field and the sheet
/// stays; closing it first makes nothing.
class BringFromChatSheet extends ConsumerStatefulWidget {
  const BringFromChatSheet({
    super.key,
    required this.source,
    required this.eventId,
    required this.item,
  });

  /// The message it comes from.
  final PlanSource source;

  /// The event whose chat holds it.
  final String eventId;

  /// What the plan reader found it brings, or empty.
  final String item;

  @override
  ConsumerState<BringFromChatSheet> createState() => _BringFromChatSheetState();
}

class _BringFromChatSheetState extends ConsumerState<BringFromChatSheet> {
  late final _item = TextEditingController(text: widget.item);

  /// The switch as the person set it; null until they touch it, when it
  /// follows whether they already bring something.
  bool? _bringIt;
  bool _adding = false;
  String? _error;
  int _tries = 0;

  @override
  void dispose() {
    _item.dispose();
    super.dispose();
  }

  String get _label => _item.text.trim();

  Future<void> _add(bool bringIt) async {
    if (_adding || _label.isEmpty) return;
    final words = AppLocalizations.of(context);
    setState(() => _adding = true);
    try {
      await ref
          .read(chatPlanRepositoryProvider)
          .bringFromMessage(
            messageId: widget.source.messageId,
            label: _label,
            bringIt: bringIt,
          );
      // The changes the event page's card may still hold are in this read.
      ref
        ..invalidate(bringListProvider(widget.eventId))
        ..invalidate(bringControllerProvider(widget.eventId));
      if (mounted) Navigator.of(context).pop(true);
    } on ChatPlanFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _adding = false;
        _error = _problem(words, failure.problem);
        _tries++;
      });
    }
  }

  static String _problem(AppLocalizations words, ChatPlanProblem problem) =>
      switch (problem) {
        ChatPlanProblem.messageNotFound ||
        ChatPlanProblem.notAMessage => words.chatPlanGone,
        ChatPlanProblem.cancelled => words.bringCancelled,
        ChatPlanProblem.bringListOff => words.bringOff,
        ChatPlanProblem.tooManyItems => words.bringFull,
        ChatPlanProblem.refused => words.bringBadLabel,
        _ => words.bringCouldntSave,
      };

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final c = context.colors;
    final own = widget.source.own;
    // What you bring now; until the list is read, nothing.
    final mine = own
        ? ref.watch(bringListProvider(widget.eventId)).value?.mine?.label
        : null;
    final bringIt = own && (_bringIt ?? mine == null);
    final title = ref
        .watch(eventDetailProvider(widget.eventId))
        .value
        ?.event
        .title;
    final item = planItemInSentence(_label);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space4,
      children: [
        AppTextField(
          label: words.chatBringNeeded,
          controller: _item,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          maxLength: ref.watch(bringLimitsProvider).value?.labelMaxLength,
          valueMovesLayout: false,
          errorText: _error,
          errorCount: _tries,
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _add(bringIt),
        ),
        if (own)
          AppListGroup(
            children: [
              AppListRow(
                kind: AppListRowKind.setting,
                title: words.chatBringIt,
                subtitle: switch ((bringIt, mine)) {
                  (true, null) => words.chatBringWillShow(item),
                  (true, final mine?) => words.chatBringSwapOn(
                    item,
                    planItemInSentence(mine),
                  ),
                  (false, final mine?) => words.chatBringSwap(
                    planItemInSentence(mine),
                  ),
                  (false, null) => words.chatBringLeaveOpen,
                },
                trailing: AppSwitch(
                  value: bringIt,
                  onChanged: _adding
                      ? null
                      : (on) => setState(() => _bringIt = on),
                  semanticLabel: words.chatBringIt,
                ),
              ),
            ],
          )
        else
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.fill,
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadii.radiusMd),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space4,
                vertical: AppSpacing.space3,
              ),
              child: Text(
                words.chatBringOpenNote,
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space2,
          children: [
            AppButton(
              label: item.isEmpty ? words.bringAdd : words.chatBringAdd(item),
              loadingLabel: words.chatBringAdding,
              loading: _adding,
              onPressed: _label.isEmpty ? null : () => _add(bringIt),
            ),
            if (title != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space1,
                ),
                child: Text(
                  words.chatBringFoot(title),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
