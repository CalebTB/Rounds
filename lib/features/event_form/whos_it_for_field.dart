import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../groups/selector/one_off_mark.dart';
import 'who_mark.dart';
import 'whos_it_for.dart';

/// New event's first field (V2CircleCreate, V2CreateWho, V2CreateOneOff):
/// "Who's it for" over the name of the group, the circle picked
/// ([circleId]), "The Usuals + guests" or "Just a guest list" ([whoFor]),
/// its mark at the start and a chevron at the end. A tap opens the sheet
/// ([onTap]).
class WhosItForField extends StatelessWidget {
  const WhosItForField({
    super.key,
    required this.choices,
    required this.circleId,
    required this.onTap,
    this.whoFor = WhoFor.group,
  });

  final WhosItFor choices;
  final String? circleId;
  final VoidCallback onTap;

  /// What is picked when no circle is.
  final WhoFor whoFor;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final circle = choices.circle(circleId);
    final guestList = circle == null && whoFor == WhoFor.guestList;
    return AppSummaryField(
      label: strings.whosItForLabel,
      title: switch (circle) {
        final circle? => circle.name,
        null => switch (whoFor) {
          WhoFor.group => choices.groupName,
          WhoFor.groupAndGuests => strings.whosItForGroupAndGuests(
            choices.groupName,
          ),
          WhoFor.guestList => strings.whosItForGuestList,
        },
      },
      detail: null,
      leading: guestList
          ? const OneOffMark.row()
          : WhoMark(choices: choices, circle: circle),
      onTap: onTap,
    );
  }
}
