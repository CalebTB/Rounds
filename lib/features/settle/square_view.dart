import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'paid_meet.dart';

/// Square with the other person (MvpSettlePaid), in the middle of the
/// screen, `space-6` in from the screen's margins: the mint tick on its
/// `avatar-lg` circle, [title] in `title-1` `space-3` under it, [line] in
/// `callout` and `text-muted`, then Done and, after a mark, Undo.
///
/// Just marked ([onUndo] given), it plays Motion 6: the circles meet and
/// the tick pops (`PaidMeet`), the title and the line rise in after the
/// glide, `durationStagger` apart, and the buttons fade in after them.
/// Without [onUndo] (nothing was left to pay when it opened) it shows still.
/// With Reduce Motion on nothing moves; it comes in on the fast crossfade.
class SquareView extends StatelessWidget {
  const SquareView({
    super.key,
    required this.title,
    required this.line,
    required this.onDone,
    this.onUndo,
    this.undoing = false,
    this.canUndo = true,
  });

  final String title;
  final String line;
  final VoidCallback onDone;

  /// Puts the shares back; null when there is no mark to undo.
  final VoidCallback? onUndo;

  /// True while a slow Undo works: it takes the loader.
  final bool undoing;

  /// False while Undo can't be sent, as offline: it shows disabled.
  final bool canUndo;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final undo = onUndo;
    final play = undo != null;
    Widget rising(int order, Widget child, {bool rises = true}) => RiseIn(
      play: play,
      order: order,
      after: AppDurations.durationSlow,
      rises: rises,
      child: child,
    );
    return AppCenteredBody(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space6,
          0,
          AppSpacing.space6,
          AppSpacing.space8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.space2,
          children: [
            Center(child: PaidMeet(play: play)),
            rising(
              0,
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space3),
                child: Semantics(
                  header: true,
                  child: WidestWordFits(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.title1.copyWith(color: c.text),
                    ),
                  ),
                ),
              ),
            ),
            rising(
              1,
              Text(
                line,
                textAlign: TextAlign.center,
                style: AppTextStyles.callout.copyWith(color: c.textMuted),
              ),
            ),
            rising(
              2,
              rises: false,
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.space2,
                  children: [
                    AppButton(label: strings.settleDone, onPressed: onDone),
                    if (undo != null)
                      AppButton(
                        label: strings.settleUndo,
                        loadingLabel: strings.settleUndoing,
                        loading: undoing,
                        size: AppButtonSize.medium,
                        tone: AppButtonTone.ghost,
                        onPressed: canUndo ? undo : null,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
