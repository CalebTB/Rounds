import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../layout/text_and_end.dart';
import '../layout/widest_word_fits.dart';
import '../motion/pressable.dart';
import '../states/circles_loader.dart';
import 'button_tone.dart';

/// The tappable action, in three sizes and eight tones: the Button
/// README's, and `surface` for an action on a plum card.
///
/// Give it a label that starts with a verb, in sentence case. A null
/// [onPressed] shows the disabled look, unless [disabledKeepsTone]. While
/// [loading], the circles loader takes the icon's place, the label becomes
/// [loadingLabel], taps are ignored and the width stays the same: give
/// every button that can load its [loadingLabel], since only then does it
/// keep room for the working face while it rests. A button without one is
/// as wide as its own label and padding, as the boards draw it.
///
/// A large button fills the width it is given; put it in a column. Heights
/// are minimums: the label wraps at large text sizes and never truncates.
/// While it works, once a word of the label would not fit beside the
/// loader, the loader goes over it, centred, so the word isn't broken
/// (`TextAndEnd`). A word wider than the whole button's room, as
/// "notifications" in `headline` is at the largest text on a small phone,
/// shrinks the label until it fits, as a paragraph's does
/// (`WidestWordFits`), rather than breaking inside itself.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = AppButtonSize.large,
    this.tone = AppButtonTone.primary,
    this.icon,
    this.loading = false,
    this.loadingLabel,
    this.disabledKeepsTone = false,
    this.matchesAppleTitle = false,
    this.fillsWidth = false,
  }) : assert(
         !loading || loadingLabel != null,
         'A button that loads says what it is doing: give it a loadingLabel, '
         'so it also keeps its width when it starts.',
       );

  final String label;
  final VoidCallback? onPressed;
  final AppButtonSize size;
  final AppButtonTone tone;
  final AppIcons? icon;
  final bool loading;

  /// What is happening while [loading] ("Sending code"), and the sign that
  /// this button can load: with it, the button is laid out for both faces
  /// while it can be pressed, so its size holds when it starts working.
  /// Every button that loads needs one.
  final String? loadingLabel;

  /// A large button beside Continue with Apple: its label takes Apple's
  /// title size (`ComponentAmounts.appleTitleSize`) and regular weight
  /// (`body`'s), so the two match (Sprint 13, decision 15). Large buttons
  /// only.
  final bool matchesAppleTitle;

  /// With a null [onPressed], keep the tone's own colours instead of the
  /// disabled look, for a button drawn in its tone that can't be tapped
  /// yet: Home's Start until Sprint 2 (decision 19). It still ignores taps,
  /// and screen readers still hear it as disabled.
  final bool disabledKeepsTone;

  /// A small or medium button that fills the width it is given rather than
  /// hugging its label, as the two answers to the Secret Santa question
  /// sit in two equal columns (MvpSantaEventAsk). A large one always fills.
  final bool fillsWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final colors = loading || onPressed != null || disabledKeepsTone
        ? ButtonColors.of(tone, c)
        : ButtonColors.disabled(c);
    final style = _textStyle.copyWith(color: colors.ink);
    final leading = icon;

    final resting = _Face(
      shown: !loading,
      icon: leading == null
          ? null
          : AppIcon(leading, color: colors.ink, size: AppSizes.iconSm),
      label: label,
      style: style,
    );
    // A button that can load, while it can be pressed, lays out both
    // faces, so it keeps its size when it starts or stops working. Only one
    // is shown and read. One that can't be pressed can't start working, and
    // one that never loads has no working face to hold room for: each lays
    // out only its resting face, and is that size.
    final content = loading || (onPressed != null && loadingLabel != null)
        ? Stack(
            alignment: Alignment.center,
            children: [
              resting,
              _Face(
                shown: loading,
                icon: loading
                    ? CirclesLoader(
                        colors: colors.loader,
                        size: LoaderSize.button,
                        announce: false,
                      )
                    : SizedBox.fromSize(
                        size: Size.square(LoaderSize.button.box),
                      ),
                label: loadingLabel ?? label,
                style: style,
                working: true,
              ),
            ],
          )
        : resting;

    Widget body = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.ground,
        borderRadius: BorderRadius.circular(_radius),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: _minHeight),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: _sidePadding,
            vertical: _endPadding,
          ),
          child: Center(widthFactor: 1, heightFactor: 1, child: content),
        ),
      ),
    );
    if (size == AppButtonSize.large || fillsWidth) {
      body = SizedBox(width: double.infinity, child: body);
    }
    if (size == AppButtonSize.small) {
      // A small button is drawn `buttonSm` tall; its tap target is still
      // `tapMin`.
      body = ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSizes.tapMin,
          minWidth: AppSizes.tapMin,
        ),
        child: Center(widthFactor: 1, heightFactor: 1, child: body),
      );
    }
    return Pressable(onTap: loading ? null : onPressed, child: body);
  }

  TextStyle get _textStyle => switch (size) {
    AppButtonSize.large when matchesAppleTitle =>
      AppTextStyles.headline.copyWith(
        fontSize: ComponentAmounts.appleTitleSize,
        fontWeight: AppTextStyles.body.fontWeight,
      ),
    AppButtonSize.large => AppTextStyles.headline,
    AppButtonSize.medium => AppTextStyles.calloutStrong,
    AppButtonSize.small => AppTextStyles.label,
  };

  double get _radius =>
      size == AppButtonSize.large ? AppRadii.radiusMd : AppRadii.radiusPill;

  double get _minHeight => switch (size) {
    AppButtonSize.large => AppSizes.buttonLg,
    AppButtonSize.medium => AppSizes.buttonMd,
    AppButtonSize.small => AppSizes.buttonSm,
  };

  double get _sidePadding =>
      size == AppButtonSize.small ? AppSpacing.space4 : AppSpacing.space5;

  /// Above and below the label. A small button has none, as the boards
  /// draw it (`padding: 0 space-4`), so it is `buttonSm` tall until the
  /// label outgrows it.
  double get _endPadding => size == AppButtonSize.small ? 0 : AppSpacing.space2;
}

/// One face of a button: an optional icon and the label, `space-2` apart
/// and centred. On the [working] face the loader goes `space-2` over the
/// label instead once a word of the label would not fit beside it. A word
/// wider than all the room shrinks the label to fit (`WidestWordFits`).
class _Face extends StatelessWidget {
  const _Face({
    required this.shown,
    required this.icon,
    required this.label,
    required this.style,
    this.working = false,
  });

  final bool shown;
  final Widget? icon;
  final String label;
  final TextStyle style;
  final bool working;

  @override
  Widget build(BuildContext context) {
    final leading = icon;
    final words = WidestWordFits(
      child: Text(label, textAlign: TextAlign.center, style: style),
    );
    final Widget face;
    if (leading == null) {
      face = words;
    } else if (working) {
      face = TextAndEnd(
        endLeads: true,
        endMaxShare: null,
        hugs: true,
        beside: AppSpacing.space2,
        underGap: AppSpacing.space2,
        end: leading,
        text: words,
      );
    } else {
      face = Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          leading,
          Flexible(child: words),
        ],
      );
    }
    return Visibility(
      visible: shown,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: face,
    );
  }
}
