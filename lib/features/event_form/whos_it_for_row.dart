import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/theme/whos_it_for_amounts.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// One choice in the Who's it for sheet (V2CircleWho): an outlined tile on
/// `bg`, at least `row-min` tall, the group's or circle's [mark], its
/// [name] in `body-strong` over [line] in `footnote` and `text-muted`, and
/// a `text` tick on the one [picked].
///
/// The tiles stack `space-1` apart with `radius-md` on the outside of the
/// stack and `radius-xs` where two meet ([first], [last]). A screen
/// reader hears it as one of a radio group. The words wrap rather than cut
/// short, so a long name and the largest text read whole.
class WhosItForRow extends StatelessWidget {
  const WhosItForRow({
    super.key,
    required this.mark,
    required this.name,
    required this.line,
    required this.picked,
    required this.first,
    required this.last,
    required this.onTap,
  });

  final Widget mark;
  final String name;
  final String line;
  final bool picked;
  final bool first;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const outer = Radius.circular(AppRadii.radiusMd);
    const inner = Radius.circular(AppRadii.radiusXs);
    return Pressable(
      onTap: onTap,
      selected: picked,
      child: DecoratedBox(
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
                mark,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                      ),
                      Text(
                        line,
                        style: AppTextStyles.footnote.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (picked)
                  Semantics(
                    label: AppLocalizations.of(context).whosItForPicked,
                    child: ExcludeSemantics(
                      child: AppIcon(
                        AppIcons.check,
                        color: c.text,
                        size: WhosItForAmounts.tickIcon,
                      ),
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
