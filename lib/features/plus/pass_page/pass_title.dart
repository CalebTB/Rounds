import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The pass page's title, "Rounds+" in `title-1`, with [chip] `space-3`
/// after it, under it once they don't fit side by side (V2PlusPass).
/// `space-2` above and `space-4` below, `space-1` in from the sides. The
/// loading view shows it with no chip.
class PassTitle extends StatelessWidget {
  const PassTitle({super.key, this.chip});

  final Widget? chip;

  /// What the page is called, which screen readers hear as it opens.
  static String wordsOf(BuildContext context) =>
      AppLocalizations.of(context).plusPassTitle;

  @override
  Widget build(BuildContext context) {
    final title = Semantics(
      header: true,
      child: WidestWordFits(
        child: Text(
          wordsOf(context),
          style: AppTextStyles.title1.copyWith(color: context.colors.text),
        ),
      ),
    );
    final beside = chip;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space2,
        AppSpacing.space1,
        AppSpacing.space4,
      ),
      child: beside == null
          ? title
          : TextAndEnd(
              text: title,
              end: beside,
              endMaxShare: null,
              follows: true,
            ),
    );
  }
}
