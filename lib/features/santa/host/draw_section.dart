import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Host setup's Draw names (MvpSantaHost): the large plum button, and
/// under it, centred in `caption` and `text-muted`, "Needs at least 3
/// people. Once names are drawn, nothing here can be changed."
///
/// A null [onDraw] is the disabled button with the same line: fewer than
/// [minPeople] are in, or something saving would conflict. With
/// [minPeople] null, while the limits load, the line says only what the
/// draw locks.
class DrawSection extends StatelessWidget {
  const DrawSection({super.key, required this.minPeople, required this.onDraw});

  final int? minPeople;
  final VoidCallback? onDraw;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final min = minPeople;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        AppButton(label: strings.santaHostDrawNames, onPressed: onDraw),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
          child: Text(
            min == null
                ? strings.santaHostDrawLocks
                : strings.santaHostDrawHint(min),
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(
              color: context.colors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}
