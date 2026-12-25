import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// A live card's layout (Chat piece 5: V2ChatCardRsvp, V2ChatCardPoll): a
/// `surface` block with the `outline` edge and `radius-lg`, `space-4` in,
/// holding [maker], [name] and [body], `space-3` apart. Under them the
/// [footer] sits on its own row across the whole card, the `border`
/// hairline above it, `space-2` in from top and bottom.
///
/// The card (`LiveCardFrame`) and its skeleton (`LiveCardSkeleton`) are
/// both laid out here, so one is the size of the other.
class LiveCardShell extends StatelessWidget {
  const LiveCardShell({
    super.key,
    required this.maker,
    required this.name,
    required this.body,
    required this.footer,
  });

  /// Who made it, its name over its detail, what it asks, and its foot.
  final Widget maker;
  final Widget name;
  final Widget body;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusLg),
        border: Border.all(color: c.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space4,
              AppSpacing.space4,
              AppSpacing.space4,
              AppSpacing.space3,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.space3,
              children: [maker, name, body],
            ),
          ),
          Divider(height: 0, color: c.border),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space4,
              vertical: AppSpacing.space2,
            ),
            child: footer,
          ),
        ],
      ),
    );
  }
}

/// A live card's frame, filled (Chat piece 5): in the card's layout
/// (`LiveCardShell`), who made it and when beside its [icon] on an
/// `avatar-sm` tile, its name in `title-2` over [detail] in `footnote`,
/// the [body] and the [footer].
class LiveCardFrame extends StatelessWidget {
  const LiveCardFrame({
    super.key,
    required this.icon,
    required this.tile,
    required this.tileInk,
    required this.maker,
    required this.time,
    required this.title,
    required this.detail,
    required this.body,
    required this.footer,
    required this.semanticLabel,
  });

  final AppIcons icon;

  /// The icon's tile and its ink: `coral-tint` and `coral-ink` for an
  /// event, `mint-tint` and `mint-ink` for a date poll.
  final Color tile;
  final Color tileInk;

  /// "Sam made an event", in `caption-strong`, and when, after a middle
  /// dot; with no [time], the words alone.
  final String maker;
  final String? time;

  final String title;
  final String detail;
  final Widget body;
  final Widget footer;

  /// "Event" or "Date poll", for a screen reader.
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final when = time;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      child: LiveCardShell(
        maker: Row(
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
                      text: maker,
                      style: AppTextStyles.captionStrong.copyWith(
                        color: c.text,
                      ),
                    ),
                    if (when != null) TextSpan(text: ' · $when'),
                  ],
                ),
                style: AppTextStyles.caption.copyWith(color: c.textMuted),
              ),
            ),
          ],
        ),
        name: Column(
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
            if (detail.isNotEmpty)
              Text(
                detail,
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
          ],
        ),
        body: body,
        footer: footer,
      ),
    );
  }
}
