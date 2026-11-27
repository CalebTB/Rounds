import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/pressable.dart';
import 'app_card.dart';

/// A section of a detail screen: a `headline` heading with an optional
/// quiet link on the right, then its content (Card README, Section card).
class AppSectionCard extends StatelessWidget {
  const AppSectionCard({
    super.key,
    required this.title,
    required this.child,
    this.linkLabel,
    this.onLink,
  }) : assert((linkLabel == null) == (onLink == null));

  final String title;
  final Widget child;

  /// The quiet link ("See all").
  final String? linkLabel;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final link = linkLabel;
    return AppCard(
      kind: AppCardKind.section,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space3,
        children: [
          Row(
            spacing: AppSpacing.space3,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: AppTextStyles.headline.copyWith(color: c.text),
                  ),
                ),
              ),
              if (link != null)
                Pressable(
                  onTap: onLink,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: AppSizes.tapMin,
                      minHeight: AppSizes.tapMin,
                    ),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        link,
                        style: AppTextStyles.callout.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          child,
        ],
      ),
    );
  }
}
