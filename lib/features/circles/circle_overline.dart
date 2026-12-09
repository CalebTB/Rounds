import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';

/// A small heading on the circle screens (V2Circle, V2CircleNew): the
/// `overline` style in capitals and `text-muted`, `space-1` in from the
/// sides, [top] above it and `space-2` under it ("In this circle · 4",
/// "Coming up", "Who's in · 3 picked").
class CircleOverline extends StatelessWidget {
  const CircleOverline(this.text, {super.key, required this.top});

  final String text;

  /// The room above it: `space-4` or `space-5`, as the board draws it.
  final double top;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.space1,
        top,
        AppSpacing.space1,
        AppSpacing.space2,
      ),
      child: Semantics(
        header: true,
        child: Text(
          text.toUpperCase(),
          style: AppTextStyles.overline.copyWith(
            color: context.colors.textMuted,
          ),
        ),
      ),
    );
  }
}
