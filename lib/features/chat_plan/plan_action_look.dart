import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'plan_action.dart';

/// How a plan action shows: its words and its icon, the same in the hold
/// menu's plan group (V2ChatHoldPlan) and on piece 6's chips
/// (V2ChatSuggest).
extension PlanActionLook on PlanAction {
  /// Its icon: a bag, a receipt, a calendar with a plus, or a calendar
  /// with its days dotted.
  AppIcons get icon => switch (this) {
    PlanAction.bring => AppIcons.planBring,
    PlanAction.split => AppIcons.planSplit,
    PlanAction.event => AppIcons.planEvent,
    PlanAction.poll => AppIcons.planPoll,
  };

  /// Its words: "Add to bring list", "Split it", "Make an event", "Start a
  /// date poll".
  String label(AppLocalizations words) => switch (this) {
    PlanAction.bring => words.chatPlanBring,
    PlanAction.split => words.chatPlanSplit,
    PlanAction.event => words.chatPlanEvent,
    PlanAction.poll => words.chatPlanPoll,
  };
}
