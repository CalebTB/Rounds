import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'list_group_position.dart';

/// Rows together in one group on `surface`, `radius-md`, with the
/// `outline` edge (ListRow README). An optional [label] sits above it in
/// `overline`, uppercase, `text-muted`.
///
/// The group sits on `bg`; the screen gives it the `space-4` side margins.
class AppListGroup extends StatelessWidget {
  const AppListGroup({super.key, required this.children, this.label});

  /// `AppListRow`s.
  final List<Widget> children;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final group = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        border: Border.all(color: c.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++)
            ListGroupPosition(isFirst: i == 0, child: children[i]),
        ],
      ),
    );
    final heading = label;
    if (heading == null) return group;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
          child: Semantics(
            header: true,
            child: Text(
              heading.toUpperCase(),
              style: AppTextStyles.overline.copyWith(color: c.textMuted),
            ),
          ),
        ),
        group,
      ],
    );
  }
}

/// Rows of an [AppListGroup] held together as one of its children, so
/// something can find them as one part, such as the Date and Time rows an
/// iPhone wheel keeps above itself, while Repeats under them can go out of
/// view (`WheelRoom`). They draw their hairlines as rows of the group do:
/// the run's first row as the group placed the run, each after it with its
/// hairline above.
class AppListRowRun extends StatelessWidget {
  const AppListRowRun({super.key, required this.children});

  /// `AppListRow`s.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final runIsFirst = ListGroupPosition.isFirstOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++)
          ListGroupPosition(isFirst: i == 0 && runIsFirst, child: children[i]),
      ],
    );
  }
}
