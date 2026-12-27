import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../button/app_icon_button.dart';
import '../icons/app_icons.dart';
import '../layout/text_and_end.dart';
import '../motion/tick_in.dart';

/// A number picked one step at a time, as Repeats' "Every" draws it in
/// the new sheet look (V2LookRepeatsCustom): on a sheet, a `surface` box
/// with the text boxes' 2px `fill` edge and `radius-md` corners, at least
/// `row-min` tall, `space-4` in at the sides. Its [label] in `body`, then
/// a `fill` minus button, the [value] in `body-strong`, at least `space-5`
/// wide and centred, and a `fill` plus button.
///
/// The value ticks as it changes (Motion 19, "The row behind takes the new
/// value"; `TickIn`). A button that would go past [min] or [max] can't be
/// pressed; with no [max], as while a limit loads, plus always can. Once
/// the label's widest word wouldn't fit beside the buttons, as at the
/// largest text on a small phone, they go under it (`TextAndEnd`).
///
/// On a page rather than a sheet ([onPage]), as the event page's "Bringing
/// anyone?" draws it (MvpEvent), the box keeps the hairline `outline`
/// edge. A [note] goes under the label in `footnote` and `text-muted`,
/// and [valueLabel] shows in place of the bare number, as "+2".
///
/// A screen reader hears it as one adjustable control named [label], its
/// value [value] (or [spokenValue]), swiped up and down to change it; the
/// two buttons are there too, named [fewerLabel] and [moreLabel].
class AppStepper extends StatelessWidget {
  const AppStepper({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    this.max,
    required this.onChanged,
    required this.fewerLabel,
    required this.moreLabel,
    this.spokenValue,
    this.note,
    this.valueLabel,
    this.onPage = false,
  });

  final String label;
  final int value;
  final int min;
  final int? max;
  final ValueChanged<int> onChanged;
  final String fewerLabel;
  final String moreLabel;
  final String? spokenValue;
  final String? note;
  final String? valueLabel;
  final bool onPage;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final canFewer = value > min;
    final top = max;
    final canMore = top == null || value < top;
    void fewer() => onChanged(value - 1);
    void more() => onChanged(value + 1);
    return Semantics(
      container: true,
      label: label,
      value: spokenValue ?? '$value',
      increasedValue: canMore ? '${value + 1}' : null,
      decreasedValue: canFewer ? '${value - 1}' : null,
      onIncrease: canMore ? more : null,
      onDecrease: canFewer ? fewer : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          border: onPage
              ? Border.all(color: c.outline)
              : Border.all(color: c.fill, width: Hairlines.ring),
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
          // The buttons' `tap-min` targets fill most of the row's height,
          // so it keeps `row-min` with `space-1` above and below them.
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space4,
              vertical: AppSpacing.space1,
            ),
            // The boards' `space-3` gaps, less the room a `tap-min` target
            // leaves round its `icon-button` circle.
            child: TextAndEnd(
              endMaxShare: null,
              beside: AppSpacing.space2,
              text: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: AppTextStyles.body.copyWith(color: c.text),
                    ),
                    if (note case final note?)
                      Text(
                        note,
                        style: AppTextStyles.footnote.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              end: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space2,
                children: [
                  AppIconButton(
                    icon: AppIcons.minus,
                    semanticLabel: fewerLabel,
                    onPressed: canFewer ? fewer : null,
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: AppSpacing.space5,
                    ),
                    child: ExcludeSemantics(
                      child: TickIn(
                        value: value,
                        child: Text(
                          valueLabel ?? '$value',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyStrong.copyWith(
                            color: c.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                  AppIconButton(
                    icon: AppIcons.plus,
                    semanticLabel: moreLabel,
                    onPressed: canMore ? more : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
