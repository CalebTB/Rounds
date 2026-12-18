import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../money/money_words.dart';
import 'chip_in_pay_body.dart';
import 'chip_in_words.dart';
import 'data/chip_in_repository.dart';

/// Chip in (V2BdayChipInPay; Builds 4 and 5): a Rounds sheet over the
/// chip-in (Motion 10), "Chip in for the stand mixer" over "Pay Jordan,
/// then mark it paid.", then your amount, the organiser's ways to pay and
/// Mark as paid (`ChipInPayBody`).
///
/// The organiser's own sheet has no ways to pay, and its line says so.
/// Once you have marked paid its line says what you put in, and you can
/// change it or take it back. Its toasts show inside it. Completes when it
/// closes; the chip-in is then read again (Motion 33).
Future<void> showChipInPaySheet(
  BuildContext context, {
  required ChipIn chipIn,
}) {
  final strings = AppLocalizations.of(context);
  final yours = chipIn.yourCents;
  return showAppSheet<void>(
    context: context,
    title: strings.chipInPayTitleOf(chipIn),
    subtitle: yours != null
        ? strings.chipInPaySubtitleIn(strings.amount(yours))
        : chipIn.youOrganise
        ? strings.chipInPaySubtitleOrganiser
        : strings.chipInPaySubtitle(chipIn.organiserName),
    builder: (_) => ToastHost(child: ChipInPayBody(chipIn: chipIn)),
  );
}
