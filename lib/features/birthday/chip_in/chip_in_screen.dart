import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/links/link_providers.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../birthday_models.dart';
import '../birthday_providers.dart';
import '../birthday_repository.dart';
import 'chip_in_form_screen.dart';
import 'chip_in_page.dart';
import 'chip_in_pay_sheet.dart';
import 'chip_in_providers.dart';
import 'chip_in_words.dart';
import 'data/chip_in_repository.dart';

/// The gift chip-in (V2BdayChipIn; bday-3, Builds 3 to 5), pushed over
/// the birthday plan in [tabRoot] from its Gift chip-in row, keeping the
/// tab bar (Motion 10). Back reads the plan's title, "Priya's birthday",
/// as the board draws it. The organiser also has the pencil, which opens
/// Change the chip-in (Decided 6).
///
/// The chip-in scrolls (`ChipInPage`), with Chip in pinned under it, which
/// opens the pay sheet (V2BdayChipInPay); once you have marked paid it
/// reads Change your part. When the sheet closes the chip-in is read
/// again, and what came in fills it (Motion 33).
///
/// Its first load shows the skeleton after the quiet wait, and a failed
/// one the error state with Try again (`LoadView`). A chip-in that was
/// cancelled, or a plan that closed or was never the caller's to see,
/// gets the way back. Pull down to read it again.
class ChipInScreen extends ConsumerWidget {
  const ChipInScreen({super.key, required this.planId, required this.tabRoot});

  final String planId;

  /// The tab it is pushed in: Crew or Home.
  final String tabRoot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final read = ref.watch(chipInProvider(planId));
    final plan = ref.watch(birthdayPlanProvider(planId));
    final shownPlan = plan.value;
    final chipIn = read.value;
    final me = ref.watch(currentPersonProvider)?.id;
    final backTitle = shownPlan == null
        ? (tabRoot == AppRoutes.crew ? strings.tabCrew : strings.tabHome)
        : strings.birthdayPlanTitle(shownPlan.personName);
    // Read, but nobody has one: it was cancelled.
    final gone =
        (read.hasValue && chipIn == null) ||
        _isNotFound(read.error) ||
        _isNotFound(plan.error);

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
        ..invalidate(chipInProvider(planId))
        ..invalidate(birthdayPlanProvider(planId));
      try {
        await ref.read(chipInProvider(planId).future);
      } on ChipInFailure {
        // The screen shows the failed read itself.
      }
    }

    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: backTitle,
        onBack: back,
        actions: [
          if (chipIn != null && chipIn.youOrganise && shownPlan != null)
            AppIconButton(
              icon: AppIcons.edit,
              semanticLabel: strings.chipInChange,
              onPressed: () =>
                  unawaited(_change(context, ref, chipIn, shownPlan)),
            ),
        ],
      ),
      body: LoadView(
        hasContent: chipIn != null && shownPlan != null && !gone,
        failed:
            gone ||
            (read.hasError && !read.hasValue) ||
            (plan.hasError && !plan.hasValue),
        working: read.isLoading || plan.isLoading,
        onRefresh: readAgain,
        content: (context) => PinnedActionBody(
          margin: AppSpacing.space4,
          actionGap: AppSpacing.space3,
          contentTop: AppSpacing.space2,
          content: ChipInPage(
            chipIn: chipIn!,
            personName: shownPlan!.personName,
            myId: me,
            onOpenLink: () => _openLink(ref, chipIn),
            onAddPayLinks: () => unawaited(_addPayLinks(context, ref)),
          ),
          action: AppButton(
            label: chipIn.yourCents == null
                ? strings.chipInButton
                : strings.chipInChangeYours,
            onPressed: () => unawaited(_chipIn(context, ref, chipIn)),
          ),
        ),
        loading: (context) => Padding(
          padding: const EdgeInsets.all(AppSpacing.space4),
          child: SkeletonList(rows: 3, semanticLabel: strings.chipInLoading),
        ),
        failure: (context, {required onRetry, required retrying}) =>
            AppCenteredBody(
              child: gone
                  ? ErrorState.wayBack(
                      title: strings.chipInGoneTitle,
                      message: strings.chipInGoneMessage,
                      backLabel: strings.eventNotFoundBack(backTitle),
                      onBack: back,
                    )
                  : ErrorState(
                      title: strings.chipInLoadFailedTitle,
                      message: strings.eventLoadFailedMessage,
                      retrying: retrying,
                      onRetry: onRetry,
                    ),
            ),
        onRetry: () => ref
          ..invalidate(chipInProvider(planId))
          ..invalidate(birthdayPlanProvider(planId)),
      ),
    );
  }

  /// Chip in: the pay sheet, then the chip-in read again, so what came in
  /// fills it (Motion 33).
  Future<void> _chipIn(
    BuildContext context,
    WidgetRef ref,
    ChipIn chipIn,
  ) async {
    await showChipInPaySheet(context, chipIn: chipIn);
    ref.invalidate(chipInProvider(planId));
  }

  /// The organiser's Change the chip-in. Cancelling it goes back to the
  /// plan, which reads "Start a chip-in" again, and says so there.
  Future<void> _change(
    BuildContext context,
    WidgetRef ref,
    ChipIn chipIn,
    BirthdayPlan plan,
  ) async {
    final strings = AppLocalizations.of(context);
    final toasts = ToastHost.maybeOf(context);
    final end = await changeChipIn(
      context,
      chipIn: chipIn,
      personName: plan.personName,
    );
    if (end != ChipInFormEnd.cancelled || !context.mounted) return;
    Navigator.of(context).pop();
    toasts?.show(AppToastMessage.confirm(strings.chipInCancelled));
  }

  /// The gift's link, in the phone's browser or the shop's app.
  void _openLink(WidgetRef ref, ChipIn chipIn) {
    final link = chipInLinkOf(chipIn);
    if (link != null) unawaited(ref.read(linkOpenerProvider).open(link));
  }

  /// The organiser's pay links are on Edit profile; the chip-in is read
  /// again when it closes, so the row goes once they are added.
  Future<void> _addPayLinks(BuildContext context, WidgetRef ref) async {
    await context.push(AppRoutes.editProfile);
    ref.invalidate(chipInProvider(planId));
  }

  /// A plan or chip-in the signed-in person can't read: trying again can't
  /// help.
  static bool _isNotFound(Object? error) =>
      error is ChipInFailure && error.problem == ChipInProblem.notFound ||
      error is BirthdayFailure && error.problem == BirthdayProblem.notFound;
}
