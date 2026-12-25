import 'package:flutter/rendering.dart' show SemanticsRole;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../groups/selector/one_off_mark.dart';
import 'who_mark.dart';
import 'whos_it_for.dart';
import 'whos_it_for_row.dart';

/// Opens Who's it for over New event (V2CircleWho, V2CreateWhoSheet): the
/// group, "Everyone in the group is invited.", then each of the person's
/// circles in it, "A circle in The Usuals. Just its 4 people are
/// invited.", then The Usuals + guests and Just a guest list (Sprint 17),
/// the one picked now ([pickedCircleId], or, with none, [pickedWhoFor])
/// ticked. Completes with the choice tapped, or null when it was closed.
Future<WhoPicked?> pickWhosItFor(
  BuildContext context, {
  required WhosItFor choices,
  required String? pickedCircleId,
  WhoFor pickedWhoFor = WhoFor.group,
}) => showAppSheet<WhoPicked>(
  context: context,
  title: AppLocalizations.of(context).whosItForLabel,
  builder: (context) => WhosItForList(
    choices: choices,
    pickedCircleId: pickedCircleId,
    pickedWhoFor: pickedWhoFor,
  ),
);

/// The sheet's choices, as tiles `space-1` apart.
class WhosItForList extends StatelessWidget {
  const WhosItForList({
    super.key,
    required this.choices,
    required this.pickedCircleId,
    this.pickedWhoFor = WhoFor.group,
  });

  final WhosItFor choices;
  final String? pickedCircleId;

  /// What is picked when no circle is.
  final WhoFor pickedWhoFor;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final circles = choices.circles;
    final circle = choices.circle(pickedCircleId);
    bool picks(WhoFor whoFor) => circle == null && pickedWhoFor == whoFor;
    void pick(WhoPicked picked) => Navigator.of(context).pop(picked);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.radioGroup,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space1,
        children: [
          WhosItForRow(
            mark: WhoMark(choices: choices),
            name: choices.groupName,
            line: strings.whosItForGroupLine,
            picked: picks(WhoFor.group),
            first: true,
            last: false,
            onTap: () => pick(const WhoPicked(null)),
          ),
          for (var i = 0; i < circles.length; i++)
            WhosItForRow(
              key: ValueKey(circles[i].id),
              mark: WhoMark(choices: choices, circle: circles[i]),
              name: circles[i].name,
              line: strings.whosItForCircleLine(
                choices.groupName,
                circles[i].memberCount,
              ),
              picked: circles[i].id == circle?.id,
              first: false,
              last: false,
              onTap: () => pick(WhoPicked(circles[i].id)),
            ),
          WhosItForRow(
            mark: WhoMark(choices: choices),
            name: strings.whosItForGroupAndGuests(choices.groupName),
            line: strings.whosItForGroupAndGuestsLine,
            picked: picks(WhoFor.groupAndGuests),
            first: false,
            last: !choices.offersGuestList,
            onTap: () => pick(const WhoPicked.whoFor(WhoFor.groupAndGuests)),
          ),
          if (choices.offersGuestList)
            WhosItForRow(
              mark: const OneOffMark.row(),
              name: strings.whosItForGuestList,
              line: strings.whosItForGuestListLine,
              picked: picks(WhoFor.guestList),
              first: false,
              last: true,
              onTap: () => pick(const WhoPicked.whoFor(WhoFor.guestList)),
            ),
        ],
      ),
    );
  }
}
