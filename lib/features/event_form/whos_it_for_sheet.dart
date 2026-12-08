import 'package:flutter/rendering.dart' show SemanticsRole;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'who_mark.dart';
import 'whos_it_for.dart';
import 'whos_it_for_row.dart';

/// Opens Who's it for over New event (V2CircleWho): the group, "Everyone
/// in the group is invited.", then each of the person's circles in it,
/// "A circle in The Usuals. Just its 4 people are invited.", the one
/// picked now ([pickedCircleId], null for the group) ticked. Completes
/// with the choice tapped, or null when it was closed.
///
/// The board's last two rows, the group plus guests and a guest list of
/// its own, are Sprint 17's, and aren't here.
Future<WhoPicked?> pickWhosItFor(
  BuildContext context, {
  required WhosItFor choices,
  required String? pickedCircleId,
}) => showAppSheet<WhoPicked>(
  context: context,
  title: AppLocalizations.of(context).whosItForLabel,
  builder: (context) =>
      WhosItForList(choices: choices, pickedCircleId: pickedCircleId),
);

/// The sheet's choices, as tiles `space-1` apart.
class WhosItForList extends StatelessWidget {
  const WhosItForList({
    super.key,
    required this.choices,
    required this.pickedCircleId,
  });

  final WhosItFor choices;
  final String? pickedCircleId;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final circles = choices.circles;
    void pick(String? circleId) =>
        Navigator.of(context).pop(WhoPicked(circleId));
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
            picked: choices.circle(pickedCircleId) == null,
            first: true,
            last: circles.isEmpty,
            onTap: () => pick(null),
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
              picked: circles[i].id == pickedCircleId,
              first: false,
              last: i == circles.length - 1,
              onTap: () => pick(circles[i].id),
            ),
        ],
      ),
    );
  }
}
