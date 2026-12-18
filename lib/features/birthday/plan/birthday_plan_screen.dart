import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/clock/freshness.dart';
import '../../../core/clock/phone_today.dart';
import '../../../core/clock/time_zone_provider.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../event/event_tab.dart';
import '../../groups/my_groups.dart';
import '../birthday_failure.dart';
import '../birthday_providers.dart';
import 'birthday_plan_page.dart';

/// What a birthday plan's back button names: the tab it was opened in,
/// Home or Crew ("‹ Home", V2BdayPlan), or the friend whose profile
/// opened it ("‹ Priya", V2BdayPlanAfter).
enum BirthdayPlanBack { tab, person }

/// A friend's birthday plan (V2BdayPlan, V2BdayPlanAfter; bday-1, Part B),
/// pushed inside the tab it was opened from, keeping the tab bar (Motion
/// 10): from a Crew tile, a friend's profile, Home's card, a push or the
/// bell (`AppRoutes.birthdayPlan`).
///
/// Its first load shows the skeleton after the quiet wait, and a failed
/// one the error state with Try again (`LoadView`). A plan the caller
/// can't read, closed or never theirs to see, gets the way back. Pull
/// down to read it again; it is read again when the app comes back to the
/// front or the day turns (`freshnessProvider`), as Home's cards are.
class BirthdayPlanScreen extends ConsumerWidget {
  const BirthdayPlanScreen({
    super.key,
    required this.planId,
    this.back = BirthdayPlanBack.tab,
  });

  final String planId;
  final BirthdayPlanBack back;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final tab = EventTab.of(context);
    ref.listen(
      freshnessProvider,
      (_, _) => ref.invalidate(birthdayPlanProvider(planId)),
    );
    final plan = ref.watch(birthdayPlanProvider(planId));
    final today = PhoneToday.of(
      ref.watch(clockProvider),
      ref.watch(phoneTimeZoneProvider),
    ).day;
    final shown = plan.value;
    final parent = back == BirthdayPlanBack.person && shown != null
        ? shown.personName
        : tab.title(strings);

    void goBack() {
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        context.go(tab.root);
      }
    }

    return AppScreen(
      topBar: AppTopBar.pushed(parentTitle: parent, onBack: goBack),
      body: LoadView(
        hasContent: plan.hasValue,
        failed: plan.hasError && !plan.hasValue,
        working: plan.isLoading,
        onRefresh: () => ref.refresh(birthdayPlanProvider(planId).future),
        content: (context) {
          final shown = plan.requireValue;
          return BirthdayPlanPage(
            plan: shown,
            today: today,
            groupName: _groupName(ref, shown.groupId),
          );
        },
        loading: (context) => Padding(
          padding: const EdgeInsets.all(AppSpacing.space4),
          child: SkeletonList(
            rows: 2,
            semanticLabel: strings.birthdayPlanLoadingLabel,
          ),
        ),
        failure: (context, {required onRetry, required retrying}) =>
            AppCenteredBody(
              child: _isGone(plan.error)
                  ? ErrorState.wayBack(
                      title: strings.birthdayPlanGoneTitle,
                      message: strings.birthdayPlanGoneMessage,
                      backLabel: strings.birthdayPlanGoneBack(parent),
                      onBack: goBack,
                    )
                  : ErrorState(
                      title: strings.birthdayPlanLoadFailedTitle,
                      message: strings.birthdayPlanLoadFailedMessage,
                      retrying: retrying,
                      onRetry: onRetry,
                    ),
            ),
        onRetry: () => ref.invalidate(birthdayPlanProvider(planId)),
      ),
    );
  }

  static bool _isGone(Object? error) =>
      error is BirthdayFailure && error.problem == BirthdayProblem.notFound;

  /// The plan's group's name as the group selector's list has it, or null
  /// while it isn't read.
  static String? _groupName(WidgetRef ref, String groupId) {
    for (final group in ref.watch(myGroupsProvider).value ?? const []) {
      if (group.groupId == groupId) return group.name;
    }
    return null;
  }
}
