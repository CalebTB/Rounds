import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'who_mark.dart';
import 'whos_it_for.dart';

/// New event's first field (V2CircleCreate): "Who's it for" over the name
/// of the group or of the circle picked ([circleId]), its mark at the
/// start and a chevron at the end. A tap opens the sheet ([onTap]).
class WhosItForField extends StatelessWidget {
  const WhosItForField({
    super.key,
    required this.choices,
    required this.circleId,
    required this.onTap,
  });

  final WhosItFor choices;
  final String? circleId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final circle = choices.circle(circleId);
    return AppSummaryField(
      label: AppLocalizations.of(context).whosItForLabel,
      title: circle?.name ?? choices.groupName,
      detail: null,
      leading: WhoMark(choices: choices, circle: circle),
      onTap: onTap,
    );
  }
}
