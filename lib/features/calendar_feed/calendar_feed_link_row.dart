import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'calendar_feed_link.dart';

/// Calendar feed's link row (MvpCalFeed): the link icon on its `bg` tile,
/// "Your private link" in `body-strong` over the shortened link in
/// `footnote` and `text-muted`, and Copy (Motion 12), which copies the
/// whole link. Laid out like a list row; put it in an `AppListGroup`.
///
/// Screen readers hear the link as "Your private calendar link", never its
/// secret. The shortened link is one word: when it is wider than its
/// line, at large text sizes, it shrinks to fit rather than break or lose
/// its end (`OneWordFits`). At the largest text on a small phone, Copy
/// goes under the words rather than squeeze them (`TextAndEnd`).
class CalendarFeedLinkRow extends StatelessWidget {
  const CalendarFeedLinkRow({super.key, required this.link});

  final CalendarFeedLink link;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        WidestWordFits(
          child: Text(
            strings.calendarFeedLinkTitle,
            style: AppTextStyles.bodyStrong.copyWith(color: c.text),
          ),
        ),
        Semantics(
          label: strings.calendarFeedLinkLabel,
          excludeSemantics: true,
          child: OneWordFits(
            link.short,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ),
      ],
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space4,
          vertical: AppSpacing.space2,
        ),
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            const AppRowIcon(AppIcons.link),
            Expanded(
              child: TextAndEnd(
                text: words,
                end: CopyButton(
                  text: link.full,
                  semanticLabel: strings.calendarFeedCopyLabel,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
