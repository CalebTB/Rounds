import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/limits_providers.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'event_answer_controller.dart';

/// "Bringing anyone?" (MvpEvent), under your RSVP while you're going: a
/// stepper on the page from 0 to `plus_ones_max` guests (5, from
/// `app_config`), its line "Just you for now." or "You and 2 guests.", and
/// the number "0" or "+2", which ticks as it changes (Motion 5).
///
/// Each step shows at once and saves behind, as an answer does
/// (`EventAnswerController.bring`); when the save fails the number goes
/// back and a problem toast says so, with Retry, which sends the same
/// number again. While the limit loads, plus can always be pressed, and
/// the server refuses anything past it.
///
/// The event page opens it under the choices when you pick Going and
/// folds it away when you pick something else (Motion 5, "'Bringing
/// anyone?' opens for Going", `Unfold`).
class BringingAnyone extends ConsumerWidget {
  const BringingAnyone({
    super.key,
    required this.eventId,
    required this.guests,
  });

  final String eventId;

  /// The guests showing now: the number just picked, or the one saved.
  final int guests;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final max = ref.watch(eventLimitsProvider).value?.plusOnesMax;
    return AppStepper(
      onPage: true,
      label: strings.eventBringingAnyone,
      note: guests == 0
          ? strings.eventBringingJustYou
          : strings.eventBringingGuests(guests),
      value: guests,
      valueLabel: strings.eventBringingValue(guests),
      spokenValue: strings.eventBringingSpoken(guests),
      min: 0,
      max: max,
      fewerLabel: strings.eventBringingFewer,
      moreLabel: strings.eventBringingMore,
      onChanged: (count) => _bring(
        // The app's own container, which outlives this page, so a Retry in
        // a toast still left showing works after the page has gone.
        ProviderScope.containerOf(context, listen: false),
        ToastHost.maybeOf(context),
        strings,
        count,
      ),
    );
  }

  Future<void> _bring(
    ProviderContainer container,
    ToastController? toasts,
    AppLocalizations strings,
    int count,
  ) async {
    final saved = await container
        .read(eventAnswerProvider(eventId).notifier)
        .bring(count);
    if (saved) return;
    toasts?.show(
      AppToastMessage.problem(
        strings.eventBringingFailed,
        onRetry: () => _bring(container, toasts, strings, count),
      ),
    );
  }
}
