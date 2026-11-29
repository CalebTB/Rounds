import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// After the draw, for someone who wasn't in it (they didn't answer, or
/// said "Not this year"): a section card saying names are drawn and that
/// there is no match for them. No match card.
class SantaNotInDraw extends StatelessWidget {
  const SantaNotInDraw({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return AppCard(
      kind: AppCardKind.section,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              strings.santaNotInDrawTitle,
              style: AppTextStyles.headline.copyWith(color: c.text),
            ),
          ),
          Text(
            strings.santaNotInDrawMessage,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ],
      ),
    );
  }
}
