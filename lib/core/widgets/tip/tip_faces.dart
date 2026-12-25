import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../button/app_button.dart';
import '../button/button_tone.dart';
import '../motion/pressable.dart';
import '../window/window_dots.dart';
import 'tip_step.dart';
import 'tip_words.dart';

/// What a tip's bubble holds at rest (V2TourStop): the title and the line,
/// then the dots, Skip (plain) and Next (primary) in one row. The last tip
/// has Done and no Skip.
class TipCompactFace extends StatelessWidget {
  const TipCompactFace({
    super.key,
    required this.step,
    required this.words,
    required this.onSkip,
    required this.onNext,
  });

  final TipStep step;
  final TipWords words;
  final VoidCallback onSkip;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space4,
    children: [
      TipWordsBlock(step: step),
      Row(
        spacing: AppSpacing.space2,
        children: [
          TipDots(step: step),
          const Spacer(),
          if (!step.last) TipSkip(label: words.skip, onTap: onSkip),
          AppButton(
            label: step.last ? words.done : words.next,
            onPressed: onNext,
            size: AppButtonSize.medium,
          ),
        ],
      ),
    ],
  );
}

/// What a tip's bubble holds when it doesn't fit at rest (V2TourLarge):
/// the title and line, scrolling once they are taller than the room the
/// buttons leave, then the dots, centred, and Next over Skip, each the
/// bubble's full width.
class TipLargeFace extends StatelessWidget {
  const TipLargeFace({
    super.key,
    required this.step,
    required this.words,
    required this.onSkip,
    required this.onNext,
  });

  final TipStep step;
  final TipWords words;
  final VoidCallback onSkip;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space4,
    children: [
      Flexible(
        child: Scrollbar(
          thumbVisibility: true,
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.space3),
            child: TipWordsBlock(step: step),
          ),
        ),
      ),
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space2,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space1),
            child: Center(child: TipDots(step: step)),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.buttonLg),
            child: SizedBox(
              width: double.infinity,
              child: AppButton(
                label: step.last ? words.done : words.next,
                onPressed: onNext,
                size: AppButtonSize.medium,
              ),
            ),
          ),
          if (!step.last)
            TipSkip(
              label: words.skip,
              onTap: onSkip,
              minHeight: AppSizes.buttonLg,
            ),
        ],
      ),
    ],
  );
}

/// The tip's title and line.
class TipWordsBlock extends StatelessWidget {
  const TipWordsBlock({super.key, required this.step});

  final TipStep step;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.space1,
    children: [
      Semantics(
        header: true,
        child: Text(
          step.title,
          style: AppTextStyles.title2.copyWith(color: context.colors.text),
        ),
      ),
      Text(
        step.line,
        style: AppTextStyles.callout.copyWith(color: context.colors.textMuted),
      ),
    ],
  );
}

/// Where the tour is: What's new's dots, the current one the pill. The
/// bubble already says "Tip 2 of 9" to a screen reader, so the dots don't
/// say it again.
class TipDots extends StatelessWidget {
  const TipDots({super.key, required this.step});

  final TipStep step;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: WindowDots(index: step.index, count: step.count, label: step.label),
  );
}

/// Skip: plain `callout-strong` words in `text-muted`, `button-md` tall
/// at least, `space-3` each side (V2TourStop).
class TipSkip extends StatelessWidget {
  const TipSkip({
    super.key,
    required this.label,
    required this.onTap,
    this.minHeight = AppSizes.buttonMd,
  });

  final String label;
  final VoidCallback onTap;
  final double minHeight;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space3),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTextStyles.calloutStrong.copyWith(
              color: context.colors.textMuted,
            ),
          ),
        ),
      ),
    ),
  );
}
