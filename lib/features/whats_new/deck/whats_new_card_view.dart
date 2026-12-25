import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../whats_new_card.dart';

/// What a feature card's window holds (V2WhatsNew, V2WhatsNewCard): the
/// drawn picture of the place the feature lives, then its `title-2`, its
/// line in `text-muted`, and the optional pin line saying where it is in
/// `text-subtle`.
///
/// The picture sits in a 16:9 `bg` frame with `radius-lg` and the 1px
/// `outline` edge. It is one image to a screen reader, heard as its label,
/// and its own text keeps its drawn size at every text size (Decided 13):
/// the words around it grow.
class WhatsNewCardView extends StatelessWidget {
  const WhatsNewCardView({super.key, required this.card});

  final WhatsNewCard card;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final where = card.where?.call(l10n);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space4,
      children: [
        Semantics(
          image: true,
          label: card.pictureLabel(l10n),
          child: ExcludeSemantics(
            child: AspectRatio(
              aspectRatio: WhatsNewAmounts.pictureAspect,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.radiusLg),
                  border: Border.all(color: c.outline),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.radiusLg),
                  child: ColoredBox(
                    color: c.bg,
                    child: MediaQuery.withNoTextScaling(
                      child: Builder(builder: card.picture),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.space1,
          children: [
            Text(
              card.title(l10n),
              style: AppTextStyles.title2.copyWith(color: c.text),
            ),
            Text(
              card.line(l10n),
              style: AppTextStyles.body.copyWith(color: c.textMuted),
            ),
            if (where != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space1),
                child: Row(
                  spacing: AppSpacing.space1,
                  children: [
                    AppIcon(
                      AppIcons.place,
                      size: WhatsNewAmounts.whereIcon,
                      color: c.textSubtle,
                    ),
                    Flexible(
                      child: Text(
                        where,
                        style: AppTextStyles.footnote.copyWith(
                          color: c.textSubtle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
