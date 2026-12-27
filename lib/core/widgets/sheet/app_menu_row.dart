import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../list_row/row_hairline.dart';
import '../motion/pressable.dart';

/// One row of an `AppMenuList` (Sheet README, Choices; V2LookMenu): at
/// least `row-min` tall, `space-3` in at the start and `space-4` at the
/// end, what leads it, its [title] over an optional [detail] line in
/// `footnote` and `text-muted`, and what sits at its end.
///
/// What leads it is a plain [icon] in `text-muted`, with no box behind
/// it, or a [mark] that says which one the row is: a group's letter, a
/// circle's mark, a date. A row may have neither.
///
/// Every row but the group's first has a 1px `border` line above it, from
/// where its words start to `space-4` short of the group's edge.
///
/// With [onTap] the row is one target and presses as every tappable
/// thing does (Motion 11). [end] is part of it: a tick, a count. Without
/// [onTap] the row is words beside a control of its own in [end], such as
/// a switch. [endButton] is a button with its own tap beside a row that
/// has one too, such as an `AppMenuRowButton`: the row's tap stops where
/// the button starts.
///
/// The words wrap rather than cut short, so the largest text reads whole,
/// unless [titleMaxLines] or [detailMaxLines] says how many lines someone's
/// own words may take before they end in "…".
class AppMenuRow extends StatelessWidget {
  const AppMenuRow({
    super.key,
    required this.title,
    this.detail,
    this.icon,
    this.mark,
    this.end,
    this.endButton,
    this.onTap,
    this.strong,
    this.destructive = false,
    this.selected,
    this.semanticLabel,
    this.titleMaxLines,
    this.detailMaxLines,
  }) : assert(icon == null || mark == null, 'An icon or a mark, not both.');

  final String title;
  final String? detail;

  /// A plain icon, in `text-muted`, or `danger` on a [destructive] row.
  final AppIcons? icon;

  /// A colored mark in the icon's place, drawn as given.
  final Widget? mark;

  /// What ends the row as part of it: a tick, a count, or a switch on a
  /// row with no [onTap].
  final Widget? end;

  /// A button at the row's end with its own tap.
  final Widget? endButton;

  final VoidCallback? onTap;

  /// Whether the title is `body-strong`. Unless given, it is where the row
  /// has a [detail] line, and `body` where it has none.
  final bool? strong;

  /// Title and icon in `danger`. Put it last.
  final bool destructive;

  /// Picked or not, for a row that is one of a group to pick from: a
  /// screen reader hears it as one of the group, the picked one "selected".
  final bool? selected;

  /// What a screen reader says for the row, in place of its own words.
  final String? semanticLabel;

  final int? titleMaxLines;
  final int? detailMaxLines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ink = destructive ? c.danger : c.text;
    final second = detail;
    final plain = icon;
    final button = endButton;
    final titleStyle = strong ?? second != null
        ? AppTextStyles.bodyStrong
        : AppTextStyles.body;

    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: titleMaxLines,
          overflow: titleMaxLines == null ? null : TextOverflow.ellipsis,
          style: titleStyle.copyWith(color: ink),
        ),
        if (second != null)
          Text(
            second,
            maxLines: detailMaxLines,
            overflow: detailMaxLines == null ? null : TextOverflow.ellipsis,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
      ],
    );
    final lead = plain == null
        ? mark
        : SizedBox(
            width: AppSizes.iconMd,
            child: Center(
              child: AppIcon(
                plain,
                size: MenuAmounts.icon,
                color: destructive ? c.danger : c.textMuted,
              ),
            ),
          );
    final content = Padding(
      padding: EdgeInsetsDirectional.only(
        start: AppSpacing.space3,
        end: button == null ? AppSpacing.space4 : 0,
      ),
      child: Row(
        spacing: AppSpacing.space3,
        children: [
          ?lead,
          Expanded(
            child: _Lined(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.space2,
                  ),
                  child: Row(
                    spacing: AppSpacing.space3,
                    children: [
                      Expanded(child: words),
                      ?end,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    final row = onTap == null
        ? content
        : Pressable(
            onTap: onTap,
            selected: selected,
            semanticLabel: semanticLabel,
            child: semanticLabel == null
                ? content
                : ExcludeSemantics(child: content),
          );
    if (button == null) return row;
    // The button's box is as tall as the row, so its part of the line sits
    // on the row's top edge and the button in the row's middle.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: row),
          _Lined(
            endInset: MenuAmounts.endButtonReach,
            child: Center(child: button),
          ),
          const SizedBox(width: AppSpacing.space4 - MenuAmounts.endButtonReach),
        ],
      ),
    );
  }
}

/// [child] under its part of the row's line: none on a group's first row.
/// The line stops [endInset] short of [child]'s end.
class _Lined extends StatelessWidget {
  const _Lined({required this.child, this.endInset = 0});

  final Widget child;
  final double endInset;

  @override
  Widget build(BuildContext context) {
    final line = RowHairline.lineFor(context);
    if (line == null) return child;
    return Stack(
      children: [
        child,
        PositionedDirectional(top: 0, start: 0, end: endInset, child: line),
      ],
    );
  }
}

/// A button at an `AppMenuRow`'s end with its own tap (V2Where, the × on
/// a recent place): its [icon] in `text-subtle`, in a box at least
/// `tap-min` wide and `row-min` tall. It presses as every tappable thing
/// does (Motion 11).
///
/// [semanticLabel] says what it does, with what to ("Remove Lake house
/// from recent places"). A null [onTap] is the button that can't be
/// tapped now: it stays, so the row keeps its shape, at half opacity
/// (`ComponentAmounts.subtleDisabledOpacity`).
class AppMenuRowButton extends StatelessWidget {
  const AppMenuRowButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final AppIcons icon;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.tapMin,
          minHeight: AppSizes.rowMin,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Opacity(
            opacity: onTap == null ? ComponentAmounts.subtleDisabledOpacity : 1,
            child: AppIcon(
              icon,
              size: MenuAmounts.endButtonIcon,
              color: context.colors.textSubtle,
            ),
          ),
        ),
      ),
    );
  }
}
