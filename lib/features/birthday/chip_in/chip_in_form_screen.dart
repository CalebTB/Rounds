import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/limits_providers.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../birthday_models.dart';
import 'chip_in_form_page.dart';
import 'chip_in_form_route.dart';
import 'chip_in_route.dart';
import 'chip_in_words.dart';
import 'data/chip_in_repository.dart';

/// How Start a chip-in or Change the chip-in closed, other than Cancel.
enum ChipInFormEnd {
  /// The chip-in started, or the organiser saved a change.
  saved,

  /// Someone else had already started one (Done when 1).
  startedBefore,

  /// The organiser cancelled it (Decided 6).
  cancelled,
}

/// Start a chip-in for [plan] (V2BdayChipInNew; Builds 2), from the plan's
/// Gift chip-in row, over the whole screen, sliding in from the side as
/// the plan's other rows' screens do (`pushChipInForm`). Once it has
/// started, the form slides away from the chip-in, already open over the
/// plan in [tabRoot] (V2BdayChipIn).
/// A second start on the same plan is refused: the first one opens, and a
/// toast says so (Done when 1).
Future<void> startChipIn(
  BuildContext context, {
  required BirthdayPlan plan,
  required String tabRoot,
}) async {
  final router = GoRouter.of(context);
  final toasts = ToastHost.maybeOf(context);
  final strings = AppLocalizations.of(context);
  final end = await pushChipInForm<ChipInFormEnd>(
    context,
    (_) => ChipInFormScreen(planId: plan.id, personName: plan.personName),
  );
  if (end == null) return;
  if (end == ChipInFormEnd.startedBefore) {
    toasts?.show(
      AppToastMessage.confirm(
        strings.chipInProblemWords(ChipInProblem.started),
      ),
    );
  }
  unawaited(
    router.push(chipInLocation(tabRoot, plan.id), extra: ChipInArrival.inPlace),
  );
}

/// The organiser's Change the chip-in (Decided 6): the same form, filled
/// in, with Save, and Cancel the chip-in while nobody else has marked
/// paid. Completes with how it closed, or null for Cancel.
Future<ChipInFormEnd?> changeChipIn(
  BuildContext context, {
  required ChipIn chipIn,
  required String personName,
}) => showChipInForm<ChipInFormEnd>(
  context,
  (_) => ChipInFormScreen(
    planId: chipIn.planId,
    personName: personName,
    chipIn: chipIn,
  ),
);

/// Start a chip-in, or with [chipIn] Change the chip-in: Cancel and the
/// title in the top bar, the fields (`ChipInFormPage`), and the main
/// button pinned at the bottom. It waits for the limits the fields take
/// (Decided 3): the skeleton, then the error state with Try again if they
/// can't be read.
class ChipInFormScreen extends ConsumerWidget {
  const ChipInFormScreen({
    super.key,
    required this.planId,
    required this.personName,
    this.chipIn,
  });

  final String planId;

  /// The birthday person's first name: "Priya can't see this."
  final String personName;

  /// The chip-in to change; null to start one.
  final ChipIn? chipIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final event = ref.watch(eventLimitsProvider);
    final money = ref.watch(moneyLimitsProvider);
    final wishes = ref.watch(santaLimitsProvider);
    final reads = [event, money, wishes];
    return Scaffold(
      body: AppScreen(
        topBar: AppTopBar.form(
          title: chipIn == null
              ? strings.chipInStartTitle
              : strings.chipInChangeTitle,
          onCancel: () => Navigator.of(context).pop(),
        ),
        body: LoadView(
          hasContent: reads.every((read) => read.hasValue),
          failed: reads.any((read) => read.hasError && !read.hasValue),
          working: reads.any((read) => read.isLoading),
          content: (context) => ChipInFormPage(
            planId: planId,
            personName: personName,
            chipIn: chipIn,
            giftMaxLength: event.requireValue.title,
            linkMaxLength: wishes.requireValue.linkUrl,
            amountMaxCents: money.requireValue.amountMaxCents,
          ),
          loading: (context) => Padding(
            padding: const EdgeInsets.all(AppSpacing.space4),
            child: SkeletonList(rows: 3, semanticLabel: strings.chipInLoading),
          ),
          failure: (context, {required onRetry, required retrying}) =>
              AppCenteredBody(
                child: ErrorState(
                  title: strings.chipInLoadFailedTitle,
                  message: strings.eventFormLoadFailedMessage,
                  onRetry: onRetry,
                  retrying: retrying,
                ),
              ),
          onRetry: () => ref
            ..invalidate(eventLimitsProvider)
            ..invalidate(moneyLimitsProvider)
            ..invalidate(santaLimitsProvider),
        ),
      ),
    );
  }
}
