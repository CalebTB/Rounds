import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/money_words.dart';

/// The top of Settle up and Owed to you (MvpSettle, MvpOwed), centred
/// `space-4` under the top bar: the person's `avatar-lg` circle in their
/// colour, then [line] ("You owe Jordan") in `callout` and `text-muted`,
/// and the amount in `amount`, `space-1` apart, with `space-2` more over
/// the line.
class BalanceHeader extends StatelessWidget {
  const BalanceHeader({
    super.key,
    required this.personId,
    required this.name,
    required this.color,
    required this.line,
    required this.cents,
  });

  final String personId;
  final String name;
  final AvatarColor color;
  final String line;
  final int cents;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.space4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space1,
        children: [
          AppAvatar(
            name: name,
            color: color,
            personId: personId,
            size: AvatarSize.lg,
          ),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space2),
            child: Text(
              line,
              textAlign: TextAlign.center,
              style: AppTextStyles.callout.copyWith(color: c.textMuted),
            ),
          ),
          WidestWordFits(
            child: Text(
              strings.amount(cents),
              textAlign: TextAlign.center,
              style: AppTextStyles.amount.copyWith(color: c.text),
            ),
          ),
        ],
      ),
    );
  }
}
