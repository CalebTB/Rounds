import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../crew/crew_providers.dart';
import '../birthday_models.dart';
import '../birthday_providers.dart';
import '../birthday_repository.dart';
import 'birthday_sign_page.dart';

/// Sign the group card (V2BdayCard, V2BdayCardSigned; bday-1, Builds 9),
/// pushed over the birthday plan in [tabRoot] from its Group card row, or
/// from Home's last-call card, keeping the tab bar (Motion 10). Back reads
/// the plan's title, "Priya's birthday", as the board draws it.
///
/// It reads the plan and its notes (`birthdayPlanProvider`,
/// `birthdayNotesProvider`), and the group for who is still to sign. Its
/// first load shows the skeleton after the quiet wait, and a failed one
/// the error state with Try again (`LoadView`); a plan the signed-in
/// person can't read, closed or their own, gets the way back. Pull down to
/// read it again.
class BirthdaySignScreen extends ConsumerWidget {
  const BirthdaySignScreen({
    super.key,
    required this.planId,
    required this.tabRoot,
  });

  final String planId;

  /// The tab it is pushed in: Crew or Home.
  final String tabRoot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final plan = ref.watch(birthdayPlanProvider(planId));
    final notes = ref.watch(birthdayNotesProvider(planId));
    final now = ref.watch(clockProvider).now();
    final shown = plan.value;
    final group = shown == null
        ? null
        : ref.watch(crewGroupProvider(shown.groupId)).value;
    final backTitle = shown == null
        ? (tabRoot == AppRoutes.crew ? strings.tabCrew : strings.tabHome)
        : strings.birthdayPlanTitle(shown.personName);

    void back() {
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        context.go(AppRoutes.birthdayPlan(tabRoot, planId));
      }
    }

    Future<void> readAgain() async {
      ref
        ..invalidate(birthdayPlanProvider(planId))
        ..invalidate(birthdayNotesProvider(planId));
      await Future.wait([
        ref.read(birthdayPlanProvider(planId).future),
        ref.read(birthdayNotesProvider(planId).future),
      ]);
    }

    final error = plan.error ?? notes.error;
    return AppScreen(
      topBar: AppTopBar.pushed(parentTitle: backTitle, onBack: back),
      body: LoadView(
        hasContent: plan.hasValue && notes.hasValue,
        failed:
            (plan.hasError && !plan.hasValue) ||
            (notes.hasError && !notes.hasValue),
        working: plan.isLoading || notes.isLoading,
        onRefresh: readAgain,
        content: (context) => BirthdaySignPage(
          plan: plan.requireValue,
          notes: notes.requireValue,
          stillToSign: group == null
              ? null
              : _stillToSign(plan.requireValue, notes.requireValue, [
                  for (final member in group.members)
                    (id: member.id, name: member.firstName),
                ]),
          now: now,
        ),
        loading: (context) => Padding(
          padding: const EdgeInsets.all(AppSpacing.space4),
          child: SkeletonList(
            rows: 3,
            semanticLabel: strings.birthdaySignLoading,
          ),
        ),
        failure: (context, {required onRetry, required retrying}) =>
            AppCenteredBody(
              child: _isNotFound(error)
                  ? ErrorState.wayBack(
                      title: strings.birthdaySignNotFoundTitle,
                      message: strings.birthdaySignNotFoundMessage,
                      backLabel: strings.eventNotFoundBack(backTitle),
                      onBack: back,
                    )
                  : ErrorState(
                      title: strings.birthdaySignLoadFailedTitle,
                      message: strings.eventLoadFailedMessage,
                      retrying: retrying,
                      onRetry: onRetry,
                    ),
            ),
        onRetry: () => ref
          ..invalidate(birthdayPlanProvider(planId))
          ..invalidate(birthdayNotesProvider(planId)),
      ),
    );
  }

  /// No such plan, or one the signed-in person can't read: trying again
  /// can't help.
  static bool _isNotFound(Object? error) =>
      error is BirthdayFailure && error.problem == BirthdayProblem.notFound;
}

/// Everyone in the group who can sign [plan] and hasn't, in name order
/// (V2BdayCardSigned: "Alex and Tess"): the [members] but the birthday
/// person and the authors of [notes].
List<String> _stillToSign(
  BirthdayPlan plan,
  List<BirthdayNote> notes,
  List<({String id, String name})> members,
) {
  final signed = {for (final note in notes) note.authorId};
  return [
    for (final member in members)
      if (member.id != plan.personId && !signed.contains(member.id))
        member.name,
  ]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
}
