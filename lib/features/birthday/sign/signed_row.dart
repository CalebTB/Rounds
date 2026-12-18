import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Where the field was, once you have signed (V2BdayCardSigned): on
/// `surface` with a 1px `outline` ring, `radius-md`, `space-3` by
/// `space-4` inside; a `mint-tint` circle with the check, "You signed" in
/// `body-strong` and [line] in `footnote`, `text-muted`; and a small Edit
/// at the end while the note can still change ([onEdit]), under the
/// words when it wouldn't fit beside them (`TextAndEnd`).
class SignedRow extends StatelessWidget {
  const SignedRow({super.key, required this.line, this.onEdit});

  final String line;

  /// Brings the field back with your note in it; null once the card has
  /// gone out, when there is no Edit.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final edit = onEdit;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.birthdaySignYouSigned,
          style: AppTextStyles.bodyStrong.copyWith(color: c.text),
        ),
        Text(line, style: AppTextStyles.footnote.copyWith(color: c.textMuted)),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        border: Border.all(color: c.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space4,
          vertical: AppSpacing.space3,
        ),
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.mintTint,
                  shape: BoxShape.circle,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints.tightFor(
                    width: AppSizes.avatarSm,
                    height: AppSizes.avatarSm,
                  ),
                  child: Center(
                    child: AppIcon(
                      AppIcons.check,
                      color: c.mintInk,
                      size: AppSizes.iconSm,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: edit == null
                  ? words
                  : TextAndEnd(
                      text: words,
                      end: Semantics(
                        label: strings.birthdaySignEditLabel,
                        button: true,
                        excludeSemantics: true,
                        child: AppButton(
                          label: strings.birthdaySignEdit,
                          onPressed: edit,
                          size: AppButtonSize.small,
                          tone: AppButtonTone.secondary,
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
