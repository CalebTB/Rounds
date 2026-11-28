import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/pressable.dart';
import '../states/circles_loader.dart';
import 'button_tone.dart';

/// The tappable action, in three sizes and seven tones (Button README).
///
/// Give it a label that starts with a verb, in sentence case. A null
/// [onPressed] shows the disabled look. While [loading], the circles loader
/// takes the icon's place, the label becomes [loadingLabel], taps are
/// ignored and the width stays the same.
///
/// A large button fills the width it is given; put it in a column. Heights
/// are minimums: the label wraps at large text sizes and never truncates.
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
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonSize size;
  final AppButtonTone tone;
  final AppIcons? icon;
  final bool loading;

  /// What is happening while [loading] ("Sending code"). Defaults to
  /// [label].
  final String? loadingLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final colors = loading || onPressed != null
        ? ButtonColors.of(tone, c)
        : ButtonColors.disabled(c);
    final style = _textStyle.copyWith(color: colors.ink);
    final leading = icon;

    // Both faces are always laid out, so the button keeps its size when
    // it starts or stops working. Only one is shown and read.
    final content = Stack(
      alignment: Alignment.center,
      children: [
        _Face(
          shown: !loading,
          icon: leading == null
              ? null
              : AppIcon(leading, color: colors.ink, size: AppSizes.iconSm),
          label: label,
          style: style,
        ),
        _Face(
          shown: loading,
          icon: loading
              ? CirclesLoader(
                  colors: colors.loader,
                  size: LoaderSize.button,
                  announce: false,
                )
              : SizedBox.fromSize(size: Size.square(LoaderSize.button.box)),
          label: loadingLabel ?? label,
          style: style,
        ),
      ],
    );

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
    if (size == AppButtonSize.large) {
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

/// One face of a button: an optional icon and the label.
class _Face extends StatelessWidget {
  const _Face({
    required this.shown,
    required this.icon,
    required this.label,
    required this.style,
  });

  final bool shown;
  final Widget? icon;
  final String label;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final leading = icon;
    return Visibility(
      visible: shown,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          ?leading,
          Flexible(
            child: Text(label, textAlign: TextAlign.center, style: style),
          ),
        ],
      ),
    );
  }
}
