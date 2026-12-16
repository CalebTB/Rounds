import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../whats_new_card.dart';

/// What the Also new window holds, always the last (V2WhatsNewAlso):
/// "Also new" in `title-2`, "Smaller things in this update." in
/// `text-muted`, then a `bg` list with `radius-lg` and the 1px `outline`
/// edge, one `callout` line a row, each beside its icon in a `surface`
/// tile, with a `border` hairline between rows.
class WhatsNewAlsoView extends StatelessWidget {
  const WhatsNewAlsoView({super.key, required this.lines});

  final List<WhatsNewAlsoLine> lines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space3,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.space1,
          children: [
            Text(
              l10n.whatsNewAlsoTitle,
              style: AppTextStyles.title2.copyWith(color: c.text),
            ),
            Text(
              l10n.whatsNewAlsoLine,
              style: AppTextStyles.body.copyWith(color: c.textMuted),
            ),
          ],
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: BorderRadius.circular(AppRadii.radiusLg),
            border: Border.all(color: c.outline),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space3,
              vertical: AppSpacing.space1,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, line) in lines.indexed)
                  _row(context, line, first: index == 0),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    WhatsNewAlsoLine line, {
    required bool first,
  }) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: c.border)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.space1),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              SizedBox(
                width: AppSizes.buttonSm,
                height: AppSizes.buttonSm,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(AppRadii.radiusXs),
                  ),
                  child: Center(
                    child: AppIcon(
                      line.icon,
                      size: WhatsNewAmounts.alsoIcon,
                      color: c.text,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  line.words(AppLocalizations.of(context)),
                  style: AppTextStyles.callout.copyWith(color: c.text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
