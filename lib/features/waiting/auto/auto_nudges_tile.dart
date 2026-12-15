import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// One tile of a stack in the Automatic nudges sheet (V2NudgeAuto): on
/// `bg` with the `outline` edge, at least `row-min` tall, its [title] in
/// `body-strong` over [note] in `footnote` and `text-muted`, and [end]
/// after them: a switch, or the tick on the pace picked.
///
/// The tiles stack `space-1` apart with `radius-md` on the outside of the
/// stack and `radius-xs` where two meet ([first], [last]). The words wrap
/// rather than cut short, so the largest text reads whole.
class AutoNudgesTile extends StatelessWidget {
  const AutoNudgesTile({
    super.key,
    required this.title,
    required this.note,
    required this.first,
    required this.last,
    this.end,
  });

  final String title;
  final String note;
  final bool first;
  final bool last;
  final Widget? end;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const outer = Radius.circular(AppRadii.radiusMd);
    const inner = Radius.circular(AppRadii.radiusXs);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: BorderRadius.vertical(
          top: first ? outer : inner,
          bottom: last ? outer : inner,
        ),
        border: Border.all(color: c.outline),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                    ),
                    Text(
                      note,
                      style: AppTextStyles.footnote.copyWith(
                        color: c.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              ?end,
            ],
          ),
        ),
      ),
    );
  }
}
