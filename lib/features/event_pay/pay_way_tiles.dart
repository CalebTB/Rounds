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

/// The pay sheet's ways to pay (V2CostPay), as rows in one bordered group
/// (`AppMenuList`; Menus piece 1): each the pay app's letter on its small
/// tile, then its title in `body-strong` over its line in `footnote` and
/// `text-muted`. Each presses as every row does (Motion 11).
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
      child: AppMenuList(children: [for (final way in ways) _WayRow(way: way)]),
    );
  }
}

class _WayRow extends StatelessWidget {
  const _WayRow({required this.way});

  final PayWay way;

  @override
  Widget build(BuildContext context) {
    return AppMenuRow(
      mark: _LetterTile(way.mark),
      title: way.title,
      detail: way.detail,
      onTap: way.onTap,
      // A way that can't be used now is still heard as a button, one
      // that is off, as it was when each way was a tile of its own.
      disabled: way.onTap == null,
    );
  }
}

/// The pay app's letter (V, C, Z), drawn as it is on "How do friends pay
/// you back?" (MvpPay): at least `avatar-sm` square, `radius-xs`, on `bg`,
/// in `body-strong`. It grows with the text. Screen readers skip it; the
/// row's title names the app.
class _LetterTile extends StatelessWidget {
  const _LetterTile(this.letter);

  final String letter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.avatarSm,
          minHeight: AppSizes.avatarSm,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: BorderRadius.circular(AppRadii.radiusXs),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.space1),
              child: Text(
                letter,
                style: AppTextStyles.bodyStrong.copyWith(color: c.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
