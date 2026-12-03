import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/limits_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'pay_links_form.dart';

/// Venmo, Cash App and Zelle, `space-3` apart (MvpPay,
/// MvpExpensePayLinks): each a text field led by its letter tile. Pay links
/// in setup and Add expense's sheet both show these, filling [form].
///
/// Each takes at most `pay_link_max_length` characters once the limit is
/// read; until then any, and the server has the last word. The keyboard's
/// next key moves down the three, and Zelle's done key calls [onDone].
class PayLinksFields extends ConsumerWidget {
  const PayLinksFields({
    super.key,
    required this.form,
    this.onDone,
    this.gap = AppSpacing.space3,
  });

  final PayLinksForm form;
  final VoidCallback? onDone;

  /// Between the fields: `space-3`, or `space-2` in Edit profile
  /// (MvpYouEdit).
  final double gap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final max = ref.watch(moneyLimitsProvider).value?.payLinkMaxLength;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: gap,
      children: [
        AppTextField(
          label: strings.payLinksVenmo,
          controller: form.venmo,
          leading: _LetterTile(strings.payLinksVenmoMark),
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          inputFormatters: [handleFormatter('@')],
          maxLength: max,
          valueMovesLayout: false,
        ),
        AppTextField(
          label: strings.payLinksCashApp,
          controller: form.cashApp,
          leading: _LetterTile(strings.payLinksCashAppMark),
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          inputFormatters: [handleFormatter(r'$')],
          maxLength: max,
          valueMovesLayout: false,
        ),
        AppTextField(
          label: strings.payLinksZelle,
          controller: form.zelle,
          leading: _LetterTile(strings.payLinksZelleMark),
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          enableSuggestions: false,
          maxLength: max,
          valueMovesLayout: false,
          onSubmitted: (_) => onDone?.call(),
        ),
      ],
    );
  }
}

/// A pay link's letter in its tile (MvpPay: V, $, Z): at least `avatar-sm`
/// square, `radius-xs`, on `bg`, in `body-strong`. It grows with the text.
/// Screen readers skip it; the field's label names the link.
class _LetterTile extends StatelessWidget {
  const _LetterTile(this.letter);

  final String letter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.avatarSm,
          minHeight: AppSizes.avatarSm,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: BorderRadius.circular(AppRadii.radiusXs),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.space1),
              child: Text(
                letter,
                style: AppTextStyles.bodyStrong.copyWith(color: c.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
