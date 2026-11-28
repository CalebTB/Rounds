import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'app_card.dart';
import 'group_letter_tile.dart';

/// The group's card, on Crew and on Home (MvpCrew, MvpCrewSolo, MvpHomeNew,
/// MvpHomeNewJoined): the hero card (`radius-lg`, `space-4`) with the
/// letter tile, an optional `overline` ("Your group"), the name in
/// `title-2`, then one more line, and an optional action on the right
/// (Crew's coral Invite).
///
/// The line is either [detail], a `callout` in `text-muted` ("8 members",
/// "Just you so far"), or [detailLine], any widget, `space-1` under the
/// name (Home's avatar stack with "3 friends joined").
///
/// The name wraps rather than cut off. When the words and the action don't
/// fit side by side, at large text sizes or on a small phone, the action
/// goes under the words.
class GroupCard extends StatelessWidget {
  const GroupCard({
    super.key,
    required this.name,
    this.overline,
    this.detail,
    this.detailLine,
    this.action,
  }) : assert(detail == null || detailLine == null);

  final String name;

  /// Shown in upper case.
  final String? overline;
  final String? detail;
  final Widget? detailLine;

  /// A small button, such as Invite.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final eyebrow = overline;
    final line = detail;
    final custom = detailLine;
    final end = action;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (eyebrow != null)
          Text(
            eyebrow.toUpperCase(),
            style: AppTextStyles.overline.copyWith(color: c.textMuted),
          ),
        Text(name, style: AppTextStyles.title2.copyWith(color: c.text)),
        if (line != null)
          Text(line, style: AppTextStyles.callout.copyWith(color: c.textMuted)),
        if (custom != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space1),
            child: custom,
          ),
      ],
    );
    return AppCard(
      kind: AppCardKind.hero,
      child: Row(
        spacing: AppSpacing.space4,
        children: [
          GroupLetterTile(name: name),
          Expanded(
            child: end == null
                ? words
                : OverflowBar(
                    alignment: MainAxisAlignment.spaceBetween,
                    spacing: AppSpacing.space4,
                    overflowSpacing: AppSpacing.space2,
                    overflowAlignment: OverflowBarAlignment.start,
                    children: [words, end],
                  ),
          ),
        ],
      ),
    );
  }
}
