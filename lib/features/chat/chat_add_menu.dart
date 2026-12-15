import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// One thing the chat's Add menu offers (V2ChatAddMenu): its name in
/// `body-strong`, its line under it in `footnote`, its icon on a `fill`
/// tile, and what tapping it does.
typedef ChatAddItem = ({
  String label,
  String line,
  AppIcons icon,
  VoidCallback onTap,
});

/// The small menu the + beside the message box opens (V2ChatAddMenu): a
/// `surface` card with `radius-md` and `shadow-float`, at least
/// `addMenuMinWidth` wide, one row per [items], a `border` line between
/// them. Each row is at least `row-min` tall, its tile `avatar-sm`.
class ChatAddMenu extends StatelessWidget {
  const ChatAddMenu({super.key, required this.items, required this.onPicked});

  final List<ChatAddItem> items;

  /// Before an item's own tap: the menu closes.
  final VoidCallback onPicked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: AppLocalizations.of(context).chatAddMenuLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: ChatCardAmounts.addMenuMinWidth,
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
                  for (final (index, item) in items.indexed) ...[
                    if (index > 0) Divider(height: 0, color: c.border),
                    _Item(
                      item: item,
                      onTap: () {
                        onPicked();
                        item.onTap();
                      },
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

class _Item extends StatelessWidget {
  const _Item({required this.item, required this.onTap});

  final ChatAddItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      semanticLabel: item.label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space2,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: c.fill,
                  shape: BoxShape.circle,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: AppSizes.avatarSm,
                    minHeight: AppSizes.avatarSm,
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: AppIcon(
                      item.icon,
                      color: c.text,
                      size: ChatCardAmounts.addMenuIcon,
                    ),
                  ),
                ),
              ),
              Flexible(
                child: ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.label,
                        style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                      ),
                      Text(
                        item.line,
                        style: AppTextStyles.footnote.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
