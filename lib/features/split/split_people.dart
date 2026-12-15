import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/money_words.dart';
import 'share_swap.dart';
import 'split_form.dart';
import 'split_share_tile.dart';

/// "Who came · 8" on Split the cost (V2CostSplit): the `overline` heading
/// in capitals and `text-muted`, `space-5` under the fields; everyone as
/// tiles two per row (`AppTileGrid`), the host first as "You" with "Paid ·
/// $15.00"; then the line under them in `footnote` and `text-muted`.
///
/// Once someone is left out the heading reads "Who came · 8, splitting
/// among 7", swapping as the shares do (Motion 31).
///
/// Split it from a chat message before the event's day ends ([going],
/// V2ExpenseFromChat; Chat piece 4) reads "Going · 8" and "Split evenly
/// among the people going." instead.
class SplitPeople extends StatelessWidget {
  const SplitPeople({super.key, required this.form, this.going = false});

  final SplitForm form;

  /// Whether they are the people Going, not who came.
  final bool going;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final all = form.came.length;
    final heading = switch ((going, form.count == all)) {
      (false, true) => strings.splitWhoCame(all),
      (false, false) => strings.splitWhoCameAmong(all, form.count),
      (true, true) => strings.splitGoing(all),
      (true, false) => strings.splitGoingAmong(all, form.count),
    };
    final muted = AppTextStyles.footnote.copyWith(color: c.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space5,
            AppSpacing.space1,
            AppSpacing.space2,
          ),
          child: Semantics(
            header: true,
            label: heading,
            child: ShareSwap(
              text: heading.toUpperCase(),
              style: AppTextStyles.overline.copyWith(color: c.textMuted),
            ),
          ),
        ),
        AppTileGrid(
          semanticLabel: strings.splitPeopleLabel,
          tiles: [
            for (final (i, person) in form.came.indexed)
              SplitShareTile(
                key: ValueKey(person.id),
                personId: person.id,
                name: person.id == form.payerId
                    ? strings.splitYou
                    : person.name,
                faceName: person.name,
                share: _share(strings, person.id),
                inSplit: form.isIn(person.id),
                order: i,
                onTap: person.id == form.payerId || form.saving
                    ? null
                    : () => form.toggle(person.id),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space2,
            AppSpacing.space1,
            0,
          ),
          child: Text(
            going
                ? strings.splitNoteGoing(AppConfig.appName)
                : strings.splitNote(AppConfig.appName),
            style: muted,
          ),
        ),
      ],
    );
  }

  /// "$15.00", "Paid · $15.00" for the host, "Left out", or nothing until
  /// there is a total.
  String _share(AppLocalizations strings, String personId) {
    final share = form.shareOf(personId);
    if (share == null) return strings.splitLeftOut;
    if (form.cents == 0) return '';
    final amount = strings.amountWithCents(share);
    return personId == form.payerId ? strings.splitPaid(amount) : amount;
  }
}
