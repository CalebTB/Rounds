import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../layout/widest_word_fits.dart';
import '../layout/text_and_end.dart';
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
/// apart, at least `row-min` tall, growing with the text size. When the
/// trailing part would crowd the words, at the largest text on a small
/// phone, it goes under them (`TextAndEnd`).
///
/// With [onTap] the whole row is the target and shows a chevron. A row
/// with a switch or a button in [trailing] has no [onTap]. A [destructive]
/// row has `danger` text, no icon and no chevron; put it last.
///
/// [inPlaceOfChevron] ends a row that goes somewhere with a control of its
/// own instead of the chevron, such as the clear button of a value that can
/// be taken away (`AppRowClear`): the event form's Time row once a time is
/// set (Sprint 2, decision 10). It stays at the end when the trailing part
/// goes under the words.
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
    this.inPlaceOfChevron,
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
  final Widget? inPlaceOfChevron;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lead = destructive ? null : leading;
    final end = trailing;
    final sub = subtitle;
    final titleStyle = kind == AppListRowKind.item
        ? AppTextStyles.bodyStrong
        : AppTextStyles.body;

    // A thing's title is someone's words and may run long: one line, then
    // "…", and its second line two (ListRow README). A setting's are the
    // app's own few words, which wrap in full at large text sizes rather
    // than lose their end ("never clip").
    // A setting's word wider than its line, as "ownership" is beside a
    // chevron at the largest text on a small phone, shrinks the title, or
    // the second line ("Notifications," under Your profile's Settings),
    // rather than break inside itself.
    final capped = kind == AppListRowKind.item;
    final titleText = Text(
      title,
      maxLines: capped ? 1 : null,
      overflow: capped ? TextOverflow.ellipsis : null,
      style: titleStyle.copyWith(color: destructive ? c.danger : c.text),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        capped ? titleText : WidestWordFits(child: titleText),
        if (sub != null)
          capped
              ? Text(
                  sub,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                )
              : WidestWordFits(
                  child: Text(
                    sub,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ),
      ],
    );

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
              child: end == null ? words : TextAndEnd(text: words, end: end),
            ),
            if (onTap != null && !destructive)
              inPlaceOfChevron ?? const AppRowChevron(),
          ],
        ),
      ),
    );

    final lined = RowHairline(hasLeading: lead != null, child: row);
    if (onTap == null) return lined;
    return Pressable(onTap: onTap, child: lined);
  }
}
