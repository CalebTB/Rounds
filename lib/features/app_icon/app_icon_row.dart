import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'app_icon_art.dart';
import 'app_icon_choice.dart';
import 'app_icon_mark.dart';

/// One icon in the picker's list (V2AppIconPick, V2AppIconLocked): its
/// picture, its name in `body-strong` (over [detail] in `footnote`, for
/// Standard), and its mark. `space-4` between the picture and the words,
/// at least `row-min` and `space-2` tall, the whole row the target. The
/// hairline above it runs from where its words start to `space-4` short
/// of the edge.
///
/// A screen reader hears the icon's name, then "on now" for the one that
/// is on, or "part of Rounds+" for one behind the lock.
class AppIconRow extends StatelessWidget {
  const AppIconRow({
    super.key,
    required this.choice,
    required this.mark,
    required this.onTap,
    this.detail,
  });

  final AppIconChoice choice;
  final AppIconMarkKind mark;
  final VoidCallback? onTap;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final name = choice.label(strings);
    final line = RowHairline.lineFor(context);
    final sub = detail;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppSizes.rowMin + AppSpacing.space2,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space4,
          vertical: AppSpacing.space2,
        ),
        child: Row(
          spacing: AppSpacing.space4,
          children: [
            AppIconArt(choice, size: AppIconAmounts.rowArt, edged: true),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  WidestWordFits(
                    child: Text(
                      name,
                      style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                    ),
                  ),
                  if (sub != null)
                    WidestWordFits(
                      child: Text(
                        sub,
                        style: AppTextStyles.footnote.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            ExcludeSemantics(child: AppIconMark(mark)),
          ],
        ),
      ),
    );
    return Pressable(
      onTap: onTap,
      semanticLabel: switch (mark) {
        AppIconMarkKind.on => strings.appIconOnNow(name),
        AppIconMarkKind.off => name,
        AppIconMarkKind.locked => strings.appIconLockedLabel(name),
      },
      selected: mark == AppIconMarkKind.locked
          ? null
          : mark == AppIconMarkKind.on,
      child: ExcludeSemantics(
        child: line == null
            ? row
            : Stack(
                children: [
                  row,
                  PositionedDirectional(
                    top: 0,
                    start:
                        AppSpacing.space4 +
                        AppIconAmounts.rowArt +
                        AppSpacing.space4,
                    end: AppSpacing.space4,
                    child: line,
                  ),
                ],
              ),
      ),
    );
  }
}
