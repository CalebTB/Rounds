import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../groups/group_summary.dart';

/// One group on Your groups (V2YouGroups): a list card with the group's
/// letter tile at `avatar-md` on [tint]; its name in `body-strong`
/// and "8 members · Jordan owns it" (or "You own it") in
/// `footnote` and `text-muted` under it; "Muted" in `footnote` and
/// `text-muted` when it is; and the chevron. When the words would crowd
/// them, at the largest text on a small phone, the tile goes above the
/// words and Muted under them (`TextAndEnd`). The whole card opens it.
///
/// Where the board cuts a long name short on one line, it wraps here, so
/// every word stays readable at the largest text on a small phone.
class YourGroupCard extends StatelessWidget {
  const YourGroupCard({
    super.key,
    required this.group,
    required this.tint,
    required this.onTap,
  });

  final GroupSummary group;
  final GroupTileTint tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final count = group.memberCount;
    final line = group.isOwner
        ? strings.youGroupLineYours(count)
        : strings.youGroupLine(count, group.ownerName);
    final quiet = AppTextStyles.footnote.copyWith(color: c.textMuted);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          group.name,
          style: AppTextStyles.bodyStrong.copyWith(color: c.text),
        ),
        Text(line, style: quiet),
      ],
    );
    return AppCard(
      onTap: onTap,
      child: Row(
        spacing: AppSpacing.space3,
        children: [
          Expanded(
            // At the largest text on a small phone the tile goes above the
            // words, and Muted under them, rather than break the name.
            child: TextAndEnd(
              endLeads: true,
              endMaxShare: null,
              end: GroupLetterTile(
                name: group.name,
                size: GroupTileSize.md,
                tint: tint,
              ),
              text: group.muted
                  ? TextAndEnd(
                      text: words,
                      end: Text(strings.yourGroupsMuted, style: quiet),
                    )
                  : words,
            ),
          ),
          const AppRowChevron(),
        ],
      ),
    );
  }
}
