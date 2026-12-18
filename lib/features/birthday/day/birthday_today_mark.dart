import 'package:material_ui/material_ui.dart';

import '../../../core/theme/birthday_day_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The crew chat's line on someone's birthday (V2BdayCrewChatDay, Builds
/// 17): centred, a `sunny-tint` pill at least `chip-md` tall, `space-3`
/// in at its sides, holding the cake and "Priya’s birthday is today" in
/// `footnote`, `sunny-ink`, its first part in `label`. It wraps rather
/// than be cut at the largest text sizes. A screen reader hears the line
/// as one note.
class BirthdayTodayMark extends StatelessWidget {
  const BirthdayTodayMark({super.key, required this.name});

  /// The birthday person's first name.
  final String name;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final line = words.chatLineBirthdayToday(name);
    final strong = words.birthdayPlanTitle(name);
    final at = line.indexOf(strong);
    final style = AppTextStyles.footnote.copyWith(color: c.sunnyInk);
    final text = at < 0
        ? TextSpan(text: line)
        : TextSpan(
            children: [
              TextSpan(text: line.substring(0, at)),
              TextSpan(
                text: strong,
                style: AppTextStyles.label.copyWith(color: c.sunnyInk),
              ),
              TextSpan(text: line.substring(at + strong.length)),
            ],
          );
    return Semantics(
      label: line,
      excludeSemantics: true,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.chipMd),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.sunnyTint,
              borderRadius: BorderRadius.circular(AppRadii.radiusPill),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space3,
                vertical: AppSpacing.space1,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space2,
                children: [
                  AppIcon(
                    AppIcons.cake,
                    size: BirthdayDayAmounts.lineCakeIcon,
                    color: c.sunnyInk,
                    ground: c.sunnyTint,
                  ),
                  Flexible(child: Text.rich(text, style: style)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
