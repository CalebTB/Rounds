import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../brand/mark_colors.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/kept_tween.dart';
import '../motion/reduce_motion.dart';
import '../states/circles_loader.dart';

/// Which line shows under the code boxes.
enum CodeLineKind { none, helper, checking, wrong, accepted }

/// The `footnote` line under the code boxes (Motion 4 · Code entry), in
/// the room it keeps (`codeLineMin`), `space-3` below the boxes:
///
/// - helper, in `text-muted`, fading in;
/// - checking, the loader before the words, fading in, read out once;
/// - wrong, in `danger` after its alert, rising `space-2` into place as it
///   fades in (the screen reads it out, `AppCodeEntry`);
/// - accepted, in `mint-ink` after a mint tick that pops in, rising into
///   place, read out once.
///
/// A line goes at once when another takes its place, as the board's do.
/// Each comes in over `durationFast` on `easeSettle`, the tick on
/// `easePop`. With Reduce Motion on nothing rises or scales: each only
/// fades in. Text never changes size.
class CodeLine extends StatelessWidget {
  const CodeLine({super.key, required this.kind, this.text});

  final CodeLineKind kind;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final still = ReduceMotion.isOn(context);
    final rises =
        !still && (kind == CodeLineKind.wrong || kind == CodeLineKind.accepted);
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.space3),
      constraints: const BoxConstraints(
        minHeight: ComponentAmounts.codeLineMin,
      ),
      alignment: AlignmentDirectional.topStart,
      child: KeptTween<double>(
        key: ValueKey(kind),
        tween: Tween(begin: 0, end: 1),
        duration: AppDurations.durationFast,
        curve: AppEasing.easeSettle,
        child: _content(context, still),
        builder: (context, t, line) => Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, rises ? AppSpacing.space2 * (1 - t) : 0),
            child: line,
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, bool still) {
    final c = context.colors;
    final words = text;
    switch (kind) {
      case CodeLineKind.none:
        return const SizedBox.shrink();
      case CodeLineKind.helper:
        if (words == null) return const SizedBox.shrink();
        return _words(words, c.textMuted);
      case CodeLineKind.checking:
        return Semantics(
          liveRegion: true,
          label: words,
          child: ExcludeSemantics(
            child: Row(
              spacing: AppSpacing.space2,
              children: [
                CirclesLoader(
                  colors: MarkColors.on(c, c.bg),
                  size: LoaderSize.button,
                  announce: words == null,
                ),
                if (words != null) Expanded(child: _words(words, c.textMuted)),
              ],
            ),
          ),
        );
      case CodeLineKind.wrong:
        return Row(
          spacing: AppSpacing.space1,
          children: [
            AppIcon(
              AppIcons.alert,
              color: c.danger,
              size: ComponentAmounts.codeAlertIcon,
            ),
            if (words != null) Expanded(child: _words(words, c.danger)),
          ],
        );
      case CodeLineKind.accepted:
        return Semantics(
          liveRegion: true,
          child: Row(
            spacing: AppSpacing.space2,
            children: [
              _Tick(still: still),
              if (words != null) Expanded(child: _words(words, c.mintInk)),
            ],
          ),
        );
    }
  }

  Widget _words(String words, Color ink) =>
      Text(words, style: AppTextStyles.footnote.copyWith(color: ink));
}

/// The right code's tick: an `on-mint` check in a `mint` circle `space-5`
/// across, popping in from nothing on `easePop` in `durationFast`, or with
/// Reduce Motion on, fading in.
class _Tick extends StatelessWidget {
  const _Tick({required this.still});

  final bool still;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: KeptTween<double>(
        tween: Tween(begin: 0, end: 1),
        duration: AppDurations.durationFast,
        curve: still ? MotionPlan.fade.curve : AppEasing.easePop,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.space1),
          decoration: BoxDecoration(
            color: c.mint,
            borderRadius: BorderRadius.circular(AppRadii.radiusPill),
          ),
          child: AppIcon(
            AppIcons.check,
            color: c.onMint,
            size: ComponentAmounts.codeTickIcon,
          ),
        ),
        builder: (context, t, tick) => Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(scale: still ? 1 : t, child: tick),
        ),
      ),
    );
  }
}
