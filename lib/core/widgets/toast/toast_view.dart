import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/pressable.dart';
import 'toast_message.dart';

/// How a toast looks (Toast README): `plum` with `on-plum` text in
/// `callout`, `radius-md`, at least `toast-min` tall, `shadow-float`.
///
/// The action is `on-plum` in `callout-strong`, never coral: coral on the
/// dark theme's plum is under 2:1.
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
                child: Row(
                  spacing: AppSpacing.space3,
                  children: [
                    if (message.kind == AppToastKind.confirm) const _Check(),
                    if (message.kind == AppToastKind.problem)
                      AppIcon(AppIcons.alert, color: c.onPlumMuted),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.space2,
                        ),
                        child: Text(
                          message.message,
                          style: AppTextStyles.callout.copyWith(
                            color: c.onPlum,
                          ),
                        ),
                      ),
                    ),
                    if (actionLabel != null)
                      Pressable(
                        onTap: onAction,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: AppSizes.tapMin,
                            minHeight: AppSizes.tapMin,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.space3,
                            ),
                            child: Center(
                              widthFactor: 1,
                              heightFactor: 1,
                              child: Text(
                                actionLabel,
                                style: AppTextStyles.calloutStrong.copyWith(
                                  color: c.onPlum,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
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
                        child: ColoredBox(color: c.coral),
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
