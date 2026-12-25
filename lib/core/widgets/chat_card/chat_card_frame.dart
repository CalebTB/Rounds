import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../card/app_card.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';

/// A live card in a chat (Chat piece 2: the headcount, V2HeadcountCard;
/// from Part E the poll): a hero `AppCard` (`radius-lg`, `space-4`) with,
/// `space-3` apart, who asked and when beside the card's [icon] on its
/// `avatar-sm` tile, the question in `title-2` with an optional [detail]
/// under it in `footnote`, the [rows] `space-2` apart, and the [footer]
/// under them.
///
/// Closed ([closed]), the whole card shows at `closedOpacity`
/// (V2HeadcountDone, Closed without one).
class ChatCardFrame extends StatelessWidget {
  const ChatCardFrame({
    super.key,
    required this.icon,
    required this.tile,
    required this.tileInk,
    required this.asker,
    required this.time,
    required this.rows,
    this.title,
    this.detail,
    this.footer = const [],
    this.closed = false,
    this.semanticLabel,
  });

  final AppIcons icon;

  /// The icon's tile and its ink: `sunny-tint` and `sunny-ink` for a
  /// headcount.
  final Color tile;
  final Color tileInk;

  /// "Priya asked", in `caption-strong`, and when, after a middle dot.
  final String asker;
  final String time;

  /// The question, or null while it is read.
  final String? title;

  /// The line under the title, such as the headcount's day.
  final String? detail;

  /// The answers or choices.
  final List<Widget> rows;

  /// Under the rows: "6 of 9 answered", a button.
  final List<Widget> footer;
  final bool closed;

  /// What a screen reader hears for the card as a whole.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final card = AppCard(
      kind: AppCardKind.hero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space3,
        children: [
          Row(
            spacing: AppSpacing.space2,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(color: tile, shape: BoxShape.circle),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: AppSizes.avatarSm,
                    minHeight: AppSizes.avatarSm,
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: AppIcon(
                      icon,
                      color: tileInk,
                      size: ChatCardAmounts.cardIcon,
                    ),
                  ),
                ),
              ),
              Flexible(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: asker,
                        style: AppTextStyles.captionStrong.copyWith(
                          color: c.text,
                        ),
                      ),
                      TextSpan(text: ' · $time'),
                    ],
                  ),
                  style: AppTextStyles.caption.copyWith(color: c.textMuted),
                ),
              ),
            ],
          ),
          if (title case final title?)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: AppTextStyles.title2.copyWith(color: c.text),
                  ),
                ),
                if (detail case final detail?)
                  Text(
                    detail,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
              ],
            ),
          if (rows.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.space2,
              children: rows,
            ),
          ...footer,
        ],
      ),
    );
    final shown = closed
        ? Opacity(opacity: ChatCardAmounts.closedOpacity, child: card)
        : card;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: shown,
    );
  }
}
