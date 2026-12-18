import 'package:material_ui/material_ui.dart';

import '../../../core/theme/sign_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'sign_crossfade.dart';

/// What the button under the field shows.
enum SignButtonFace {
  /// Sign the card, pressable once there are words ([SignButton.onSign]).
  sign,

  /// Sign the card while the note is on its way.
  sending,

  /// Greyed, with a check: "Signed" (Motion 34), once the note landed.
  signed,

  /// Nothing: the signed page, opened again (V2BdayCardSigned).
  none,
}

/// Sign the card (V2BdayCard): the large `plum` button. Pressed, a `plum`
/// ring grows from it and fades (Motion 34, "Tap", `xRing`); once the
/// note lands it fades out and "Signed" fades in, greyed with a check
/// ([SignCrossfade]). With Reduce Motion on there is no ring.
class SignButton extends StatefulWidget {
  const SignButton({super.key, required this.face, required this.onSign});

  final SignButtonFace face;

  /// Null while there is nothing to send, or no connection.
  final VoidCallback? onSign;

  @override
  State<SignButton> createState() => _SignButtonState();
}

class _SignButtonState extends State<SignButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ring = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationFast,
  );

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  void _pressed() {
    if (!ReduceMotion.isOn(context)) _ring.forward(from: 0);
    widget.onSign?.call();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final onSign = widget.onSign;
    final face = switch (widget.face) {
      SignButtonFace.sign || SignButtonFace.sending => AppButton(
        key: const ValueKey(SignButtonFace.sign),
        label: strings.birthdaySignCard,
        loading: widget.face == SignButtonFace.sending,
        loadingLabel: strings.birthdaySignSigning,
        onPressed: onSign == null ? null : _pressed,
      ),
      SignButtonFace.signed => AppButton(
        key: const ValueKey(SignButtonFace.signed),
        label: strings.birthdaySignSigned,
        icon: AppIcons.check,
        onPressed: null,
      ),
      SignButtonFace.none => const SizedBox.shrink(
        key: ValueKey(SignButtonFace.none),
      ),
    };
    final c = context.colors;
    final ringCurve = CurvedAnimation(
      parent: _ring,
      curve: AppEasing.easeSettle,
    );
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        SignCrossfade(child: face),
        // A shape with no words in it, so it may grow.
        Positioned.fill(
          child: IgnorePointer(
            child: OverflowBox(
              maxWidth: double.infinity,
              maxHeight: double.infinity,
              child: AnimatedBuilder(
                animation: ringCurve,
                builder: (context, _) => _ring.isAnimating
                    ? Opacity(
                        opacity:
                            SignAmounts.ringOpacity * (1 - ringCurve.value),
                        child: Transform.scale(
                          scale:
                              SignAmounts.ringFrom +
                              (1 - SignAmounts.ringFrom) * ringCurve.value,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: c.plum,
                              shape: BoxShape.circle,
                            ),
                            child: const SizedBox(
                              width: AppSizes.avatarLg,
                              height: AppSizes.avatarLg,
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
