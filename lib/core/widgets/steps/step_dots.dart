import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';

/// Where a person is in a short run of setup steps, for the top bar: the
/// current step a `plum` pill `space-6` wide, the others `lavender` dots
/// (MvpProfile and MvpGroup). A screen reader hears "Step 1 of 2".
///
/// A drawing, so it keeps its size at every text size.
class StepDots extends StatelessWidget {
  const StepDots({super.key, required this.step, required this.total})
    : assert(step >= 1 && step <= total);

  /// The current step, from 1.
  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: AppLocalizations.of(context).stepDotsLabel(step, total),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: ComponentAmounts.stepDot,
          children: [
            for (var i = 1; i <= total; i++)
              SizedBox(
                width: i == step ? AppSpacing.space6 : ComponentAmounts.stepDot,
                height: ComponentAmounts.stepDot,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: i == step ? c.plum : c.lavender,
                    borderRadius: BorderRadius.circular(AppRadii.radiusPill),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
