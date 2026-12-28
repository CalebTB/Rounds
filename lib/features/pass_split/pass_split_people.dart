import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/money_words.dart';
import 'pass_split_form.dart';
import 'pass_split_tile.dart';

/// Everyone in the group as tiles, two per row, the buyer first as "You"
/// (V2PlusSplit, V2PlusSplitLeftOut), and the line under them. A tap leaves
/// someone out, or puts them back, and every share changes in place.
class PassSplitPeople extends StatelessWidget {
  const PassSplitPeople({super.key, required this.form});

  final PassSplitForm form;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final amounts = form.shares.amounts;
    String share(String personId) {
      final cents = amounts[personId];
      if (cents == null) return strings.passSplitNotIn;
      final amount = strings.amountWithCents(cents);
      return personId == form.buyerId ? strings.passSplitPaid(amount) : amount;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppTileGrid(
          semanticLabel: strings.passSplitPeopleLabel,
          tiles: [
            for (final person in form.members)
              PassSplitTile(
                key: ValueKey(person.id),
                personId: person.id,
                name: person.id == form.buyerId
                    ? strings.passSplitYou
                    : person.firstName,
                faceName: person.firstName,
                share: share(person.id),
                inSplit: form.isIn(person.id),
                onTap: person.id == form.buyerId
                    ? null
                    : () => form.toggle(person.id),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space3,
            AppSpacing.space1,
            0,
          ),
          child: Text(
            strings.passSplitNote(AppConfig.appName),
            style: AppTextStyles.footnote.copyWith(
              color: context.colors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}
