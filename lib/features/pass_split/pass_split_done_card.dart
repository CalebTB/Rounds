import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'pass_cost.dart';
import 'pass_split_words.dart';

/// Where the offer was, once [cost] is split (V2PlusThanksDone): "Split
/// among 7" over "$3.57 each. It's in everyone's Money tab.", with a check
/// at the end, in `mint-ink` on `mint-tint`. A screen reader says it as it
/// comes.
class PassSplitDoneCard extends StatelessWidget {
  const PassSplitDoneCard({super.key, required this.cost});

  final PassCost cost;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.mintTint,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.space4,
            AppSpacing.space3,
            AppSpacing.space3,
            AppSpacing.space3,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      strings.passSplitAmong(cost.peopleCount),
                      style: AppTextStyles.calloutStrong.copyWith(
                        color: c.mintInk,
                      ),
                    ),
                    Text(
                      strings.passSplitDoneLine(cost),
                      style: AppTextStyles.footnote.copyWith(color: c.mintInk),
                    ),
                  ],
                ),
              ),
              AppIcon(
                AppIcons.check,
                size: PassSplitAmounts.doneCheck,
                color: c.mintInk,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
