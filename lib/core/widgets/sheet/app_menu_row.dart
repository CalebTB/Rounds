import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../layout/widest_word_fits.dart';
import '../list_row/row_hairline.dart';
import '../motion/pressable.dart';
import 'menu_row_layout.dart';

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
/// A [disabled] row is a choice that can't be picked now, as a way to pay
/// is while offline: it stays as it is and takes no tap, and a screen
/// reader hears a button that is disabled.
///
/// The words wrap rather than cut short, so the largest text reads whole,
/// unless [titleMaxLines] or [detailMaxLines] says how many lines someone's
/// own words may take before they end in "…". With [wordsFit], a word
/// wider than its line shrinks its text whole rather than break inside
/// itself (`WidestWordFits`).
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
    this.disabled = false,
    this.selected,
    this.semanticLabel,
    this.titleMaxLines,
    this.detailMaxLines,
    this.wordsFit = false,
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

  /// A choice that can't be picked now. [onTap] isn't called.
  final bool disabled;

  /// Picked or not, for a row that is one of a group to pick from: a
  /// screen reader hears it as one of the group, the picked one "selected".
  final bool? selected;

  /// What a screen reader says for the row, in place of its own words.
  final String? semanticLabel;

  final int? titleMaxLines;
  final int? detailMaxLines;

  /// Whether the title and the second line each shrink to keep their
  /// widest word whole, as an event's title does beside its date at the
  /// largest text on a small phone. A line with a most of lines ends in
  /// "…" instead.
  final bool wordsFit;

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

    Widget line(String text, TextStyle style, int? maxLines) {
      final words = Text(
        text,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
        style: style,
      );
      return wordsFit && maxLines == null
          ? WidestWordFits(child: words)
          : words;
    }

    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        line(title, titleStyle.copyWith(color: ink), titleMaxLines),
        if (second != null)
          line(
            second,
            AppTextStyles.footnote.copyWith(color: c.textMuted),
            detailMaxLines,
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
    // The words' box carries the row's line, so it is as tall as the row
    // whatever leads it (`MenuRowLayout`).
    final wordsAndEnd = _Lined(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.space2),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              Expanded(child: words),
              ?end,
            ],
          ),
        ),
      ),
    );
    final content = Padding(
      padding: EdgeInsetsDirectional.only(
        start: AppSpacing.space3,
        end: button == null ? AppSpacing.space4 : 0,
      ),
      child: lead == null
          ? wordsAndEnd
          : MenuRowLayout(
              lead: lead,
              body: wordsAndEnd,
              gap: AppSpacing.space3,
            ),
    );
    final row = onTap == null && !disabled
        ? content
        : Pressable(
            onTap: disabled ? null : onTap,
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
    // The child takes the height the row gives it, so its own words stay
    // in the row's middle.
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        PositionedDirectional(top: 0, start: 0, end: endInset, child: line),
      ],
    );
  }
}
