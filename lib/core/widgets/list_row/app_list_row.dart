import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/pressable.dart';
import 'row_hairline.dart';
import 'row_parts.dart';

/// What a row holds, which sets its title style (ListRow README).
enum AppListRowKind {
  /// A thing (a person, an event, a balance): title in `body-strong`.
  item,

  /// A setting or a destination: title in `body`.
  setting,
}

/// One line of a grouped list: leading, text and trailing, `space-3`
/// apart, at least `row-min` tall, growing with the text size.
///
/// With [onTap] the whole row is the target and shows a chevron. A row
/// with a switch or a button in [trailing] has no [onTap]. A [destructive]
/// row has `danger` text, no icon and no chevron; put it last.
class AppListRow extends StatelessWidget {
  const AppListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.kind = AppListRowKind.item,
    this.destructive = false,
  });

  final String title;

  /// One `footnote` line in `text-muted`; it may wrap to two.
  final String? subtitle;

  /// An `AppAvatar` at `avatar-sm`, or an `AppRowIcon`.
  final Widget? leading;

  /// An `AppRowValue`, an `AppSwitch`, a small `AppButton` or an amount.
  final Widget? trailing;
  final VoidCallback? onTap;
  final AppListRowKind kind;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lead = destructive ? null : leading;
    final end = trailing;
    final sub = subtitle;
    final titleStyle = kind == AppListRowKind.item
        ? AppTextStyles.bodyStrong
        : AppTextStyles.body;

    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space4,
          vertical: AppSpacing.space2,
        ),
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            ?lead,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle.copyWith(
                      color: destructive ? c.danger : c.text,
                    ),
                  ),
                  if (sub != null)
                    Text(
                      sub,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.footnote.copyWith(
                        color: c.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            ?end,
            if (onTap != null && !destructive) const AppRowChevron(),
          ],
        ),
      ),
    );

    final lined = RowHairline(hasLeading: lead != null, child: row);
    if (onTap == null) return lined;
    return Pressable(onTap: onTap, child: lined);
  }
}
