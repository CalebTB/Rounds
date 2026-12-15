import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/auto_nudges_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'auto_nudges.dart';
import 'auto_nudges_providers.dart';
import 'auto_nudges_tile.dart';
import 'auto_nudges_words.dart';

/// Automatic nudges (V2NudgeAuto): a sheet titled "Automatic nudges",
/// "Rounds asks for you, for Friendsgiving only." under it, three switches
/// (Answers, Payments, The bring list), How often at most (Once a day,
/// Every 2 days, Once a week) and the limits under them. It rises over Who
/// hasn't as every sheet does (Motion 10).
///
/// Every switch and pace saves at once (`AutoNudgesController.change`), and
/// the row behind takes it; the sheet stays up until it is closed, as the
/// board's has no Done. A change that didn't save goes back, and a problem
/// toast says so, its Retry trying again.
Future<void> showAutoNudgesSheet(
  BuildContext context, {
  required String eventId,
  required String eventTitle,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<void>(
    context: context,
    title: strings.autoNudgesTitle,
    subtitle: strings.autoNudgesSheetNote(AppConfig.appName, eventTitle),
    builder: (_) => ToastHost(child: AutoNudgesChoices(eventId: eventId)),
  );
}

/// The sheet's switches, paces and limits, for [eventId].
class AutoNudgesChoices extends ConsumerWidget {
  const AutoNudgesChoices({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final c = context.colors;
    final nudges = ref.watch(autoNudgesProvider(eventId)).value;
    if (nudges == null) return const SizedBox.shrink();
    void change(AutoNudges next) => _change(context, ref, next);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space4,
      children: [
        Semantics(
          container: true,
          label: strings.autoNudgesAsksLabel(AppConfig.appName),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space1,
            children: [
              _SwitchTile(
                title: strings.autoNudgesAnswers,
                note: strings.autoNudgesAnswersNote,
                value: nudges.answers,
                first: true,
                onChanged: (on) => change(nudges.copyWith(answers: on)),
              ),
              _SwitchTile(
                title: strings.autoNudgesPayments,
                note: strings.autoNudgesPaymentsNote,
                value: nudges.payments,
                onChanged: (on) => change(nudges.copyWith(payments: on)),
              ),
              _SwitchTile(
                title: strings.autoNudgesBring,
                note: strings.autoNudgesBringNote,
                value: nudges.bring,
                last: true,
                onChanged: (on) => change(nudges.copyWith(bring: on)),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space2,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space1,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  strings.autoNudgesPaceHeading.toUpperCase(),
                  style: AppTextStyles.overline.copyWith(color: c.textMuted),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.space1,
              children: [
                for (final pace in AutoNudgePace.values)
                  _PaceTile(
                    pace: pace,
                    picked: pace == nudges.pace,
                    onTap: () => change(nudges.copyWith(pace: pace)),
                  ),
              ],
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
          child: Text(
            strings.autoNudgesLimits,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ),
      ],
    );
  }

  Future<void> _change(
    BuildContext context,
    WidgetRef ref,
    AutoNudges next,
  ) async {
    // Read before the wait, as the sheet may have closed by then.
    final toasts = ToastHost.maybeOf(context);
    final strings = AppLocalizations.of(context);
    final controller = ref.read(autoNudgesProvider(eventId).notifier);
    Future<void> send() async {
      if (await controller.change(next)) return;
      toasts?.show(
        AppToastMessage.problem(strings.autoNudgesFailed, onRetry: send),
      );
    }

    await send();
  }
}

/// One of the three switches.
class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.title,
    required this.note,
    required this.value,
    required this.onChanged,
    this.first = false,
    this.last = false,
  });

  final String title;
  final String note;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return AutoNudgesTile(
      title: title,
      note: note,
      first: first,
      last: last,
      end: AppSwitch(value: value, semanticLabel: title, onChanged: onChanged),
    );
  }
}

/// One pace: the whole tile is the target, and the one [picked] ends in a
/// `text` tick. A screen reader hears it as one of a radio group.
class _PaceTile extends StatelessWidget {
  const _PaceTile({
    required this.pace,
    required this.picked,
    required this.onTap,
  });

  final AutoNudgePace pace;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      selected: picked,
      child: AutoNudgesTile(
        title: strings.autoNudgesPaceName(pace),
        note: strings.autoNudgesPaceNote(pace),
        first: pace == AutoNudgePace.values.first,
        last: pace == AutoNudgePace.values.last,
        end: picked
            ? Semantics(
                label: strings.autoNudgesPicked,
                child: ExcludeSemantics(
                  child: AppIcon(
                    AppIcons.check,
                    color: c.text,
                    size: AutoNudgesAmounts.tickIcon,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
