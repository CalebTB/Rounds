import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The plum top of the Buy screen (V2PlusBuy): Close and Restore, "Rounds+"
/// in `display` with its plus in `sunny`, and [line] in `callout` under it.
///
/// [onRestore] is null while it can't be pressed; [restores] is false where
/// there is no Restore at all.
class BuyHeader extends StatelessWidget {
  const BuyHeader({
    super.key,
    required this.line,
    required this.under,
    required this.onClose,
    required this.onRestore,
    this.sides = BuyBar.words,
    this.restores = true,
  });

  /// Null until the group is read; its room is kept.
  final String? line;

  /// Between the line and the end of the plum.
  final double under;

  /// The margins of the title and [line].
  final EdgeInsets sides;
  final VoidCallback onClose;
  final VoidCallback? onRestore;
  final bool restores;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final title = strings.plusBuyTitle;
    final plus = title.length - 1;
    return Padding(
      padding: EdgeInsets.only(
        top: MediaQuery.viewPaddingOf(context).top,
        bottom: under,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          BuyBar(
            start: BuyClose(onClose: onClose),
            end: restores ? _Restore(onTap: onRestore) : null,
          ),
          Padding(
            padding: sides,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.space1,
              children: [
                Semantics(
                  header: true,
                  label: title,
                  excludeSemantics: true,
                  child: WidestWordFits(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: title.substring(0, plus)),
                          TextSpan(
                            text: title.substring(plus),
                            style: AppTextStyles.display.copyWith(
                              color: c.sunny,
                            ),
                          ),
                        ],
                      ),
                      style: AppTextStyles.display.copyWith(color: c.onPlum),
                    ),
                  ),
                ),
                Text(
                  line ?? '',
                  style: AppTextStyles.callout.copyWith(color: c.onPlumMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The row over the title, `top-bar` tall at least, with [start] and [end]
/// at the board's margins once their tap targets are counted.
class BuyBar extends StatelessWidget {
  const BuyBar({super.key, this.start, this.end});

  final Widget? start;
  final Widget? end;

  /// The margins of the plum's words.
  static const EdgeInsets words = EdgeInsets.symmetric(
    horizontal: AppSpacing.space4 + AppSpacing.space2,
  );

  /// The same where the text is large and the photos have gone
  /// (V2PlusBuyLarge).
  static const EdgeInsets wordsLarge = EdgeInsets.symmetric(
    horizontal: AppSpacing.space4,
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space3),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.topBar),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          start ?? const SizedBox.shrink(),
          if (end case final end?) Flexible(child: end),
        ],
      ),
    ),
  );
}

/// Close, on the plum: an `icon-button` circle of `surface` in a `tap-min`
/// target.
class BuyClose extends StatelessWidget {
  const BuyClose({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onClose,
      semanticLabel: AppLocalizations.of(context).sheetClose,
      child: SizedBox.fromSize(
        size: const Size.square(AppSizes.tapMin),
        child: Center(
          child: SizedBox.fromSize(
            size: const Size.square(AppSizes.iconButton),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.surface,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: AppIcon(
                  AppIcons.close,
                  size: AppSizes.iconSm,
                  color: c.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Restore extends StatelessWidget {
  const _Restore({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppSizes.tapMin,
        minWidth: AppSizes.tapMin,
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AppSpacing.space2,
            end: AppSpacing.space3,
          ),
          child: KeptOpacity(
            opacity: onTap == null ? PlusBuyAmounts.plansWorking : 1,
            duration: AppDurations.durationFast,
            curve: AppEasing.easeSettle,
            child: WidestWordFits(
              child: Text(
                AppLocalizations.of(context).plusBuyRestore,
                style: AppTextStyles.calloutStrong.copyWith(
                  color: context.colors.onPlum,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
