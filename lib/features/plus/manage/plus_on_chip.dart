import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// "On" with its check, beside Rounds+ on the group's row and on the pass
/// page (V2PlusManageOn, V2PlusPass).
///
/// With [landing] it pops in as the row says On (Motion 68): the pill
/// grows on `easePop` while its word fades in. With Reduce Motion on it
/// only fades.
class PlusOnChip extends StatelessWidget {
  const PlusOnChip({super.key, this.landing});

  /// How far it has landed, 0 to 1. Null for a chip that is just there.
  final Animation<double>? landing;

  @override
  Widget build(BuildContext context) {
    final landing = this.landing;
    final still = ReduceMotion.isOn(context);
    final chip = AppChip(
      label: AppLocalizations.of(context).plusPassOn,
      tone: AppChipTone.positive,
      compact: true,
      showCheck: true,
      landing: still ? null : landing,
    );
    return still && landing != null
        ? FadeTransition(opacity: landing, child: chip)
        : chip;
  }
}
