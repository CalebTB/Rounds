import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../layout/scrolls_when_taller.dart';
import '../layout/text_and_end.dart';
import '../motion/pressable.dart';
import 'toast_message.dart';

/// How a toast looks (Toast README): `plum` with `on-plum` text in
/// `callout`, `radius-md`, at least `toast-min` tall, `shadow-float`.
///
/// The check or the alert leads the message, and goes over it once the
/// message's widest word would not fit beside it.
///
/// The action is `on-plum` in `callout-strong`, never coral: coral on the
/// dark theme's plum is under 2:1. It sits after the message, or under it
/// at the end once it would take more than a third of the width it
/// shares with the message, or once the message's widest word would not
/// fit beside it (`TextAndEnd`), as at large text sizes. A message taller
/// than the room scrolls inside the toast.
class AppToastView extends StatelessWidget {
  const AppToastView({
    super.key,
    required this.message,
    required this.onAction,
    this.timeLeft,
  });

  final AppToastMessage message;
  final VoidCallback onAction;

  /// The share of the Undo time left, 1 down to 0, for the coral bar.
  final Animation<double>? timeLeft;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final radius = BorderRadius.circular(AppRadii.radiusMd);
    final actionLabel = switch (message.kind) {
      AppToastKind.confirm => null,
      AppToastKind.undo => words.toastUndo,
      AppToastKind.problem => words.toastRetry,
    };
    final drain = message.kind == AppToastKind.undo ? timeLeft : null;
    final said = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.space2),
      child: _Message(
        message.message,
        style: AppTextStyles.callout.copyWith(color: c.onPlum),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.plum,
        borderRadius: radius,
        boxShadow: context.shadows.shadowFloat,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.toastMin),
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: AppSpacing.space4,
                  end: actionLabel == null
                      ? AppSpacing.space4
                      : AppSpacing.space1,
                  top: AppSpacing.space1,
                  bottom: AppSpacing.space1,
                ),
                child: _Lead(
                  icon: switch (message.kind) {
                    AppToastKind.confirm => const _Check(),
                    AppToastKind.problem => AppIcon(
                      AppIcons.alert,
                      color: c.onPlumMuted,
                    ),
                    AppToastKind.undo => null,
                  },
                  child: actionLabel == null
                      ? said
                      : TextAndEnd(
                          text: said,
                          end: _Action(label: actionLabel, onTap: onAction),
                          endMaxShare: ComponentAmounts.toastActionMaxShare,
                          underGap: 0,
                          underAtEnd: true,
                        ),
                ),
              ),
            ),
            if (drain != null)
              PositionedDirectional(
                start: 0,
                end: 0,
                bottom: 0,
                child: ExcludeSemantics(
                  child: AnimatedBuilder(
                    animation: drain,
                    builder: (context, _) => FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: drain.value,
                      child: SizedBox(
                        height: Hairlines.drain,
                        child: ColoredBox(color: c.accentOnPrimary),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The toast's words. At large text a long message can be taller than
/// the room the toast has; only then does it scroll inside the toast, so
/// the action stays shown. Whether it is taller is read from the words as
/// they are drawn, Bold Text included (`ScrollsWhenTaller`).
class _Message extends StatelessWidget {
  const _Message(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) =>
      ScrollsWhenTaller(child: Text(text, style: style));
}

/// The confirm toast's check or the problem toast's alert, `space-3`
/// before the message, centred on it, and over it once the message's
/// widest word would not fit beside the icon (`TextAndEnd`). It takes the
/// message's `space-2` above and below, so it fits in `toast-min`.
class _Lead extends StatelessWidget {
  const _Lead({required this.icon, required this.child});

  final Widget? icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shown = icon;
    if (shown == null) return child;
    return TextAndEnd(
      endLeads: true,
      endMaxShare: null,
      beside: AppSpacing.space3,
      underGap: 0,
      end: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.space2),
        child: shown,
      ),
      text: child,
    );
  }
}

/// The Undo or Retry action: `on-plum` in `callout-strong`, at least
/// `tap-min` square.
class _Action extends StatelessWidget {
  const _Action({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.tapMin,
          minHeight: AppSizes.tapMin,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space3),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: AppTextStyles.calloutStrong.copyWith(
                color: context.colors.onPlum,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The confirm toast's `mint` circle with its `on-mint` check.
class _Check extends StatelessWidget {
  const _Check();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox.fromSize(
      size: const Size.square(AppSizes.iconMd),
      child: DecoratedBox(
        decoration: BoxDecoration(color: c.mint, shape: BoxShape.circle),
        child: Center(
          child: AppIcon(
            AppIcons.check,
            color: c.onMint,
            size: AppSizes.iconSm,
          ),
        ),
      ),
    );
  }
}
