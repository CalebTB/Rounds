import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'apple_sign_in_button.dart';

/// Under Log in's Send link (MvpLogin): a `fill` rule with "or" in
/// footnote `text-muted` on it, `space-3` from each side, then Continue
/// with Apple in Apple's black style, `space-2` apart. Only on a phone that
/// offers Apple; the screen asks before it shows this.
class OrAppleSignIn extends StatelessWidget {
  const OrAppleSignIn({super.key, this.toasts});

  /// Where Apple's failure toast shows (`AppleSignInButton.toasts`).
  final ToastController? Function()? toasts;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rule = Expanded(child: Divider(height: 0, color: c.fill));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space2,
      children: [
        Row(
          spacing: AppSpacing.space3,
          children: [
            rule,
            Text(
              AppLocalizations.of(context).appleSignInOr,
              style: AppTextStyles.footnote.copyWith(color: c.textMuted),
            ),
            rule,
          ],
        ),
        AppleSignInButton(toasts: toasts),
      ],
    );
  }
}
