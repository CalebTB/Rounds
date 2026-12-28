import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The layout of the cards Rounds posts in an event's chat about its
/// photos (V2ChatPhotoAsk, V2ChatPhotoCount, V2ChatClearsSoon): a `surface`
/// block with the `outline` edge and `radius-lg`, `space-4` in. "Rounds"
/// and when beside [icon] on a `sunny` tile, then [title] in `title-2`,
/// [children], and the [buttons], one across the card or two sharing it.
///
/// When the title or the buttons change, the new ones fade in over the old
/// in `duration-fast` (Motion 57, "The question becomes a count").
class PhotoAskFrame extends StatelessWidget {
  const PhotoAskFrame({
    super.key,
    required this.icon,
    required this.time,
    required this.title,
    required this.children,
    required this.buttons,
  });

  final AppIcons icon;

  /// When it was posted, as the thread words a time.
  final String time;
  final String title;

  /// What is under the title, each with its own room above it.
  final List<Widget> children;
  final List<AppButton> buttons;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: AppLocalizations.of(context).photosEventPage,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.radiusLg),
          border: Border.all(color: c.outline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _Maker(icon: icon, time: time),
              const SizedBox(height: AppSpacing.space3),
              _Fades(
                child: Semantics(
                  key: ValueKey(title),
                  header: true,
                  child: Text(
                    title,
                    style: AppTextStyles.title2.copyWith(color: c.text),
                  ),
                ),
              ),
              ...children,
              if (buttons.isNotEmpty) const SizedBox(height: AppSpacing.space3),
              _Fades(
                child: _Buttons(
                  key: ValueKey(
                    [for (final button in buttons) button.label].join('\n'),
                  ),
                  buttons: buttons,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A line of words under the title, in `footnote`, `space-1` below it.
class PhotoAskLine extends StatelessWidget {
  const PhotoAskLine(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.space1),
    child: Text(
      words,
      style: AppTextStyles.footnote.copyWith(color: context.colors.textMuted),
    ),
  );
}

/// "Rounds · 10:00 AM" beside the tile.
class _Maker extends StatelessWidget {
  const _Maker({required this.icon, required this.time});

  final AppIcons icon;
  final String time;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      spacing: AppSpacing.space2,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(color: c.sunnyTint, shape: BoxShape.circle),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSizes.avatarSm,
              minHeight: AppSizes.avatarSm,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: AppIcon(
                icon,
                color: c.sunnyInk,
                size: ChatCardAmounts.cardIcon,
              ),
            ),
          ),
        ),
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: AppConfig.appName,
                  style: AppTextStyles.captionStrong.copyWith(color: c.text),
                ),
                TextSpan(text: ' · $time'),
              ],
            ),
            style: AppTextStyles.caption.copyWith(color: c.textMuted),
          ),
        ),
      ],
    );
  }
}

/// The buttons side by side, as wide and as tall as each other; past the
/// ordinary text sizes, where half a card is too narrow for their words,
/// one under the other.
class _Buttons extends StatelessWidget {
  const _Buttons({super.key, required this.buttons});

  final List<AppButton> buttons;

  @override
  Widget build(BuildContext context) {
    if (buttons.isEmpty) return const SizedBox.shrink();
    final size = AppTextStyles.calloutStrong.fontSize!;
    final large =
        MediaQuery.textScalerOf(context).scale(size) >
        size * ComponentAmounts.ordinaryTextMaxScale;
    if (large) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: buttons,
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space2,
        children: [for (final button in buttons) Expanded(child: button)],
      ),
    );
  }
}

/// [child] fading in over the one before it, which takes no room as it
/// goes.
class _Fades extends StatelessWidget {
  const _Fades({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => KeptSwitcher(
    duration: MotionPlan.fade.duration,
    switchInCurve: MotionPlan.fade.curve,
    switchOutCurve: MotionPlan.fade.curve,
    layoutBuilder: (current, previous) => Stack(
      alignment: AlignmentDirectional.topStart,
      fit: StackFit.passthrough,
      children: [
        for (final leaving in previous)
          Positioned(
            key: leaving.key,
            top: 0,
            left: 0,
            right: 0,
            child: ExcludeSemantics(child: IgnorePointer(child: leaving)),
          ),
        if (current != null) KeyedSubtree(key: current.key, child: current),
      ],
    ),
    child: child,
  );
}
