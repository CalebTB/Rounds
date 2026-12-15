import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// One way to pay on the pay sheet: the pay app's letter, what a tap does
/// and the line under it.
@immutable
class PayWay {
  const PayWay({
    required this.mark,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final String mark;
  final String title;
  final String detail;

  /// Null while it can't be used, as offline.
  final VoidCallback? onTap;
}

/// The pay sheet's ways to pay (V2CostPay): a stack of outlined `bg`
/// tiles `space-1` apart, `radius-md` on the outside of the stack and
/// `radius-xs` where two meet, as a sheet's action tiles are
/// (`AppSheetActions`); each at least `row-min` tall, `space-2` by
/// `space-3` in, the pay app's letter on a `surface` tile as wide as a row
/// avatar, then its title in `body-strong` over its line in `footnote` and
/// `text-muted`. Each presses as every tile does (Motion 11).
class PayWayTiles extends StatelessWidget {
  const PayWayTiles({super.key, required this.label, required this.ways});

  /// What a screen reader calls them together, "Ways to pay".
  final String label;
  final List<PayWay> ways;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space1,
        children: [
          for (var i = 0; i < ways.length; i++)
            _WayTile(
              way: ways[i],
              first: i == 0,
              last: i == ways.length - 1,
            ),
        ],
      ),
    );
  }
}

class _WayTile extends StatelessWidget {
  const _WayTile({required this.way, required this.first, required this.last});

  final PayWay way;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: way.onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.bg,
          border: Border.all(color: c.outline),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(first ? AppRadii.radiusMd : AppRadii.radiusXs),
            bottom: Radius.circular(
              last ? AppRadii.radiusMd : AppRadii.radiusXs,
            ),
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space3,
              vertical: AppSpacing.space2,
            ),
            child: Row(
              spacing: AppSpacing.space3,
              children: [
                ExcludeSemantics(
                  child: SizedBox.fromSize(
                    size: const Size.square(AppSizes.avatarSm),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(AppRadii.radiusXs),
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            way.mark,
                            style: AppTextStyles.label.copyWith(color: c.text),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        way.title,
                        style: AppTextStyles.bodyStrong.copyWith(
                          color: c.text,
                        ),
                      ),
                      Text(
                        way.detail,
                        style: AppTextStyles.footnote.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
