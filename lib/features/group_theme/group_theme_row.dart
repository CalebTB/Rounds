import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'group_theme_mark.dart';
import 'group_theme_preview.dart';
import 'group_theme_words.dart';

/// One theme in the picker (V2ThemePick): its preview, its name in
/// `body-strong` over its line in `footnote`, and its mark. The row wears
/// the theme itself, on the light or dark side the phone is on, whatever
/// the app wears around it. The one [picked] has a `plum` line round it.
///
/// When the pick moves, the check pops in and the line fades in with it,
/// both in `durationFast`, and the old ones fade out (Motion 72). First
/// built, they are in place.
///
/// A screen reader hears the theme's name, then "on now" for the one
/// picked.
class GroupThemeRow extends StatefulWidget {
  const GroupThemeRow({
    super.key,
    required this.theme,
    required this.picked,
    required this.onTap,
  });

  final GroupTheme theme;
  final bool picked;
  final VoidCallback onTap;

  @override
  State<GroupThemeRow> createState() => _GroupThemeRowState();
}

class _GroupThemeRowState extends State<GroupThemeRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _on = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationFast,
    value: widget.picked ? 1 : 0,
  );

  @override
  void didUpdateWidget(GroupThemeRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.picked == oldWidget.picked) return;
    if (widget.picked) {
      _on.forward();
    } else {
      _on.reverse();
    }
  }

  @override
  void dispose() {
    _on.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final name = widget.theme.label(strings);
    return Pressable(
      onTap: widget.onTap,
      semanticLabel: widget.picked ? strings.groupThemeOnNow(name) : name,
      selected: widget.picked,
      child: ExcludeSemantics(
        child: Theme(
          data: AppTheme.of(widget.theme, Theme.of(context).brightness),
          child: _Face(theme: widget.theme, on: _on),
        ),
      ),
    );
  }
}

/// The row as it is drawn, in the colours of the theme around it.
class _Face extends StatelessWidget {
  const _Face({required this.theme, required this.on});

  final GroupTheme theme;
  final Animation<double> on;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final radius = BorderRadius.circular(AppRadii.radiusMd);
    Widget edge(BoxBorder border) => DecoratedBox(
      decoration: BoxDecoration(borderRadius: radius, border: border),
    );
    return DecoratedBox(
      decoration: BoxDecoration(color: c.bg, borderRadius: radius),
      child: Stack(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.rowMin + AppSpacing.space4,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.space2,
                AppSpacing.space2,
                AppSpacing.space4,
                AppSpacing.space2,
              ),
              child: Row(
                spacing: AppSpacing.space3,
                children: [
                  const GroupThemePreview(),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        WidestWordFits(
                          child: Text(
                            theme.label(strings),
                            style: AppTextStyles.bodyStrong.copyWith(
                              color: c.text,
                            ),
                          ),
                        ),
                        WidestWordFits(
                          child: Text(
                            theme.detail(strings),
                            style: AppTextStyles.footnote.copyWith(
                              color: c.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  GroupThemeMark(on: on),
                ],
              ),
            ),
          ),
          Positioned.fill(child: edge(Border.all(color: c.border))),
          Positioned.fill(
            child: FadeTransition(
              opacity: on,
              child: edge(Border.all(color: c.plum, width: Hairlines.ring)),
            ),
          ),
        ],
      ),
    );
  }
}
