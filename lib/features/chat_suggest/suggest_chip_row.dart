import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat_plan/plan_action.dart';
import '../chat_plan/plan_action_look.dart';
import 'suggest_chip.dart';

/// The chips under your message, then Not now (V2ChatSuggest,
/// V2ChatSuggestMore), on the end edge, wrapping onto a second line when
/// the words are large. A screen reader hears them as one group that only
/// you see.
///
/// Each rises into place (Motion 44, "the chip rises"): up `space-2` and
/// in from clear on `easeSettle` in `durationFast`, once its row has
/// opened (`durationBase`). With Reduce Motion on it is in place, and the
/// row around it crossfades (`Unfold`).
class SuggestChipRow extends StatelessWidget {
  const SuggestChipRow({
    super.key,
    required this.actions,
    required this.onUse,
    required this.onNotNow,
  });

  /// What's offered, in the message's order.
  final List<PlanAction> actions;
  final ValueChanged<PlanAction> onUse;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    Widget rise(Key key, Widget child) =>
        RiseIn(key: key, after: AppDurations.durationBase, child: child);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: words.chatSuggestOnlyYou,
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.space2,
          runSpacing: AppSpacing.space2,
          children: [
            for (final action in actions)
              rise(
                ValueKey(action),
                SuggestChip(
                  icon: action.icon,
                  label: suggestLabel(action, words),
                  onTap: () => onUse(action),
                ),
              ),
            rise(
              const ValueKey('not now'),
              SuggestNotNow(label: words.chatSuggestNotNow, onTap: onNotNow),
            ),
          ],
        ),
      ),
    );
  }
}

/// A chip's words: the hold menu's, except one day's, which reads "Make it
/// an event" (V2ChatSuggest).
String suggestLabel(PlanAction action, AppLocalizations words) =>
    action == PlanAction.event ? words.chatSuggestEvent : action.label(words);
