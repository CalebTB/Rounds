import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../app_icon/app_icon_art.dart';
import '../app_icon/app_icon_choice.dart';
import 'cost_kind.dart';

/// The picture that starts a cost's row in Money, Settle up and Owed to
/// you: the money icon on its tile, or for a Rounds+ pass's cost the Rounds
/// mark at the same size (V2PlusMoney). It says nothing to a screen reader:
/// the row says what the cost is.
class CostMark extends StatelessWidget {
  const CostMark(this.kind, {super.key});

  final CostKind kind;

  @override
  Widget build(BuildContext context) => switch (kind) {
    CostKind.event => const ExcludeSemantics(child: AppRowIcon(AppIcons.money)),
    CostKind.pass => const AppIconArt(
      AppIconChoice.standard,
      size: AppSizes.avatarSm,
    ),
  };
}
