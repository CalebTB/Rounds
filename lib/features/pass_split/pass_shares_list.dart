import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import 'pass_share_field.dart';
import 'pass_split_form.dart';

/// Everyone in, each with their amount to type (V2PlusSplitUneven): change
/// one and the rest even out, the leftover cents on the buyer's.
class PassSharesList extends StatelessWidget {
  const PassSharesList({super.key, required this.form});

  final PassSplitForm form;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final shares = form.shares;
    final amounts = shares.amounts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppListGroup(
          children: [
            for (final person in form.members)
              if (amounts[person.id] case final cents?)
                _Row(
                  key: ValueKey(person.id),
                  person: person,
                  mine: person.id == form.buyerId,
                  cents: cents,
                  maxCents: shares.maxCents,
                  onTyped: (cents) => form.type(person.id, cents),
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
            strings.passSplitSharesNote,
            style: AppTextStyles.footnote.copyWith(
              color: context.colors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.person,
    required this.mine,
    required this.cents,
    required this.maxCents,
    required this.onTyped,
  });

  final CrewMember person;
  final bool mine;
  final int cents;
  final int maxCents;
  final ValueChanged<int> onTyped;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return RowHairline(
      hasLeading: true,
      endInset: AppSpacing.space4,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              AppAvatar(
                name: person.firstName,
                color: AvatarColor.forPerson(person.id),
                personId: person.id,
              ),
              Expanded(
                child: TextAndEnd(
                  text: Text(
                    mine ? strings.passSplitYou : person.firstName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyStrong.copyWith(
                      color: context.colors.text,
                    ),
                  ),
                  end: PassShareField(
                    label: mine
                        ? strings.passSplitYourShare
                        : strings.passSplitShareOf(person.firstName),
                    cents: cents,
                    maxCents: maxCents,
                    onTyped: onTyped,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
