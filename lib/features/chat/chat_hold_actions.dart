import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The hold menu's actions under the held message (V2ChatHold,
/// V2ChatHoldOwn): Reply, Copy, then Report on a friend's message or
/// Delete on your [own], in `danger`. A card (Chat piece 2, Builds 19)
/// has no Copy ([onCopy] null), and its asker gets Close while it is open
/// ([onCloseCard]), before Delete. A `surface` card with `radius-md`
/// and `shadow-float`, at least `menuMinWidth` wide; each action at least
/// `tap-min` tall, its words in `body` and its icon at the end, a
/// `border` line between them.
class ChatHoldActions extends StatelessWidget {
  const ChatHoldActions({
    super.key,
    required this.own,
    required this.onReply,
    required this.onCopy,
    required this.onDelete,
    required this.onReport,
    this.onCloseCard,
  });

  final bool own;
  final VoidCallback onReply;
  final VoidCallback? onCopy;
  final VoidCallback? onCloseCard;
  final VoidCallback onDelete;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final actions = [
      (words.chatReply, AppIcons.reply, onReply, false),
      if (onCopy case final copy?) (words.chatCopy, AppIcons.copy, copy, false),
      if (onCloseCard case final close?)
        (words.chatHoldClose, AppIcons.close, close, false),
      if (own)
        (words.chatDelete, AppIcons.trash, onDelete, true)
      else
        (words.chatReport, AppIcons.flag, onReport, true),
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, (label, icon, onTap, danger))
                      in actions.indexed) ...[
                    if (index > 0) Divider(height: 0, color: c.border),
                    _Action(
                      label: label,
                      icon: icon,
                      onTap: onTap,
                      color: danger ? c.danger : c.text,
                    ),
                  ],
                ],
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
