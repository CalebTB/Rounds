import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'search_card.dart';

/// Search before anything is typed: one card that says what it finds,
/// events, messages and places (V2SearchEmpty). Nothing in it is tapped.
class SearchIntro extends StatelessWidget {
  const SearchIntro({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return SearchCard(
      children: [
        _IntroRow(
          icon: AppIcons.calendar,
          ground: c.coralTint,
          ink: c.coralInk,
          title: strings.searchKindEvents,
          line: strings.searchIntroEvents,
        ),
        _IntroRow(
          icon: AppIcons.searchMessages,
          ground: c.fill,
          ink: c.text,
          title: strings.searchKindMessages,
          line: strings.searchIntroMessages,
        ),
        _IntroRow(
          icon: AppIcons.searchPlace,
          ground: c.mintTint,
          ink: c.mintInk,
          title: strings.searchKindPlaces,
          line: strings.searchIntroPlaces,
        ),
      ],
    );
  }
}

class _IntroRow extends StatelessWidget {
  const _IntroRow({
    required this.icon,
    required this.ground,
    required this.ink,
    required this.title,
    required this.line,
  });

  final AppIcons icon;
  final Color ground;
  final Color ink;
  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space4,
          vertical: AppSpacing.space3,
        ),
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            SearchKindTile(
              ground: ground,
              ink: ink,
              icon: AppIcon(icon, size: SearchAmounts.kindIcon, color: ink),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                  ),
                  Text(
                    line,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
