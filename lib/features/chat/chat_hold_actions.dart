import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// One of the hold menu's plan actions (Chat piece 4): its words, its
/// icon, and what tapping it does.
typedef ChatHoldItem = ({String label, AppIcons icon, VoidCallback onTap});

/// The hold menu's actions under the held message (V2ChatHold,
/// V2ChatHoldOwn): Reply, Copy, then Report on a friend's message or
/// Delete on your [own], in `danger`. A card (Chat piece 2, Builds 19)
/// has no Copy ([onCopy] null), and its asker gets Close while it is open
/// ([onCloseCard]), before Delete. A `surface` card with `radius-md`
/// and `shadow-float`, at least `menuMinWidth` wide; each action at least
/// `tap-min` tall, its words in `body` and its icon at the end, a
/// `border` line between them.
///
/// Chat piece 4 (V2ChatHoldPlan): the message's [plan] actions make a
/// group of their own under Reply and Copy, and Delete or Report one
/// below it, each group set off by a `space-2` band of `fill`. With no
/// plan actions the menu is as it was.
class ChatHoldActions extends StatelessWidget {
  const ChatHoldActions({
    super.key,
    required this.own,
    required this.onReply,
    required this.onCopy,
    required this.onDelete,
    required this.onReport,
    this.onCloseCard,
    this.plan = const [],
  });

  final bool own;
  final VoidCallback onReply;
  final VoidCallback? onCopy;
  final VoidCallback? onCloseCard;
  final VoidCallback onDelete;
  final VoidCallback onReport;

  /// The plan group: Add to bring list, Split it, Make an event, Start a
  /// date poll, as the message offers them.
  final List<ChatHoldItem> plan;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final first = <ChatHoldItem>[
      (label: words.chatReply, icon: AppIcons.reply, onTap: onReply),
      if (onCopy case final copy?)
        (label: words.chatCopy, icon: AppIcons.copy, onTap: copy),
      if (onCloseCard case final close?)
        (label: words.chatHoldClose, icon: AppIcons.close, onTap: close),
    ];
    final last = own
        ? (label: words.chatDelete, icon: AppIcons.trash, onTap: onDelete)
        : (label: words.chatReport, icon: AppIcons.flag, onTap: onReport);
    final groups = plan.isEmpty
        ? [
            [...first, last],
          ]
        : [
            first,
            plan,
            [last],
          ];
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: words.chatMenuLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: ChatReactionAmounts.menuMinWidth,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadii.radiusMd),
            ),
            boxShadow: context.shadows.shadowFloat,
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadii.radiusMd),
            ),
            child: IntrinsicWidth(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (g, group) in groups.indexed) ...[
                      if (g > 0)
                        ColoredBox(
                          color: c.fill,
                          child: const Padding(
                            padding: EdgeInsets.only(top: AppSpacing.space2),
                          ),
                        ),
                      for (final (index, item) in group.indexed) ...[
                        if (index > 0) Divider(height: 0, color: c.border),
                        _Action(
                          label: item.label,
                          icon: item.icon,
                          onTap: item.onTap,
                          color:
                              g == groups.length - 1 &&
                                  index == group.length - 1
                              ? c.danger
                              : c.text,
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.icon,
    required this.onTap,
    required this.color,
  });

  final String label;
  final AppIcons icon;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space4,
          vertical: AppSpacing.space2,
        ),
        child: Row(
          spacing: AppSpacing.space4,
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Text(
                  label,
                  style: AppTextStyles.body.copyWith(color: color),
                ),
              ),
            ),
            AppIcon(icon, color: color, size: ChatReactionAmounts.menuIcon),
          ],
        ),
      ),
    ),
  );
}
