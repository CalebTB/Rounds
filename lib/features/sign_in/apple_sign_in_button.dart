import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/auth/sign_in_failure.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Continue with Apple (Sprint 13): Apple's own button, which signs in
/// through `AppleSignIn` and shows its own failure. Nothing when the phone
/// doesn't offer it (an iPhone only, decision 2). Welcome, Log in and the
/// invite link's Make your account sheet use it.
///
/// Apple allows only its own colours (set 1's build notes): its black
/// style in light and its white style in dark, from the theme
/// (`SystemLook.appleButton`), unless [style] says otherwise: Welcome
/// always takes the white one, over its plum.
/// Apple's button is `button-lg` tall with `radius-md` corners, as the
/// boards' large buttons are, and keeps its own type size at every text
/// size, as Apple's native button does, so it never outgrows its height.
///
/// A sign-in that lands moves the router on by itself. Closing Apple's
/// sheet does nothing. A sign-in that doesn't work says so in a problem
/// toast, whose Retry opens Apple's sheet again: in [toasts]' host when
/// given, for a button pinned outside its screen's, or else in the nearest
/// `ToastHost`.
class AppleSignInButton extends ConsumerStatefulWidget {
  const AppleSignInButton({super.key, this.style, this.toasts});

  /// Apple's style, when not the theme's.
  final SignInWithAppleButtonStyle? style;

  /// Where the failure toast shows, when not the nearest `ToastHost`.
  final ToastController? Function()? toasts;

  @override
  ConsumerState<AppleSignInButton> createState() => _AppleSignInButtonState();
}

class _AppleSignInButtonState extends ConsumerState<AppleSignInButton> {
  /// Apple's sheet or Supabase is answering: a second tap waits. The
  /// button isn't drawn disabled, since Apple allows no other colours.
  bool _working = false;

  Future<void> _signIn() async {
    if (_working) return;
    final toasts = (widget.toasts?.call() ?? ToastHost.maybeOf(context))
      ?..hide();
    final failed = AppLocalizations.of(context).appleSignInFailed;
    _working = true;
    try {
      await ref.read(appleSignInProvider).signIn();
    } on SignInFailure {
      if (mounted) {
        toasts?.show(AppToastMessage.problem(failed, onRetry: _signIn));
      }
    } finally {
      _working = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(appleSignInProvider).available) {
      return const SizedBox.shrink();
    }
    return MediaQuery.withNoTextScaling(
      child: SignInWithAppleButton(
        text: AppLocalizations.of(context).welcomeContinueWithApple,
        height: AppSizes.buttonLg,
        style: widget.style ?? _themed(context.systemLook.appleButton),
        borderRadius: const BorderRadius.all(
          Radius.circular(AppRadii.radiusMd),
        ),
        onPressed: _signIn,
      ),
    );
  }

  static SignInWithAppleButtonStyle _themed(AppleButtonTone tone) =>
      switch (tone) {
        AppleButtonTone.black => SignInWithAppleButtonStyle.black,
        AppleButtonTone.white => SignInWithAppleButtonStyle.white,
      };
}
