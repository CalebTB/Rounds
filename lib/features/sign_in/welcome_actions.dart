import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/auth/sign_in_method.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'apple_sign_in_button.dart';
import 'sign_in_link_toasts.dart';
import 'welcome_terms.dart';

/// Welcome's ways in, `space-2` apart (MvpWelcome): a large button for each
/// sign-in method this phone offers (decision 2), Continue with email first
/// in coral, then Continue with Apple on an iPhone, Apple's own white
/// button; then Log in, quiet on the plum. Under them, once the terms page
/// exists, "By continuing you agree to the Terms and Privacy Policy."
/// (`WelcomeTerms`, Sprint 15), arriving with the buttons in Motion 1.
///
/// In development and profile builds only, a quieter link under them opens
/// "Sign in as" a test person (decision 11). `kReleaseMode` is a constant,
/// so a release build keeps no link.
class WelcomeActions extends ConsumerWidget {
  const WelcomeActions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final methods = ref.watch(signInMethodsProvider);
    final testPeople = !kReleaseMode && ref.watch(signInAsOfferedProvider);
    final terms = ref.watch(welcomeTermsPageProvider);
    // Sign in with Apple's problem toast shows here, over the bottom of
    // the ways in, where a host around the whole screen would put it; so
    // does the email link's (decision 28).
    return ToastHost(
      child: SignInLinkToasts(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.space2,
          children: [
            for (final method in methods)
              _MethodButton(
                method: method,
                besideApple: methods.contains(SignInMethod.apple),
              ),
            if (methods.contains(SignInMethod.email))
              Center(
                child: AppButton(
                  label: strings.welcomeLogIn,
                  size: AppButtonSize.medium,
                  tone: AppButtonTone.onPlum,
                  onPressed: () => context.go(AppRoutes.logIn),
                ),
              ),
            if (terms != null) WelcomeTerms(page: terms),
            if (testPeople)
              Center(
                child: AppButton(
                  label: strings.welcomeSignInAsTestPerson,
                  size: AppButtonSize.small,
                  tone: AppButtonTone.onPlum,
                  onPressed: () => context.go(AppRoutes.signInAs),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One sign-in method's large button.
class _MethodButton extends StatelessWidget {
  const _MethodButton({required this.method, required this.besideApple});

  final SignInMethod method;

  /// Apple's button is here too: the other buttons take its title size
  /// (decision 15).
  final bool besideApple;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    switch (method) {
      case SignInMethod.email:
        return AppButton(
          label: strings.welcomeContinueWithEmail,
          tone: AppButtonTone.accent,
          matchesAppleTitle: besideApple,
          onPressed: () => context.go(AppRoutes.signIn),
        );
      // Apple's own button, always its white style on Welcome (set 1's
      // build notes).
      case SignInMethod.apple:
        return const AppleSignInButton(style: SignInWithAppleButtonStyle.white);
      // Google has no way in yet, and its switch stays off until it does
      // (decision 2).
      case SignInMethod.google:
        return AppButton(
          label: strings.welcomeContinueWithGoogle,
          tone: AppButtonTone.surface,
          matchesAppleTitle: besideApple,
          disabledKeepsTone: true,
          onPressed: null,
        );
    }
  }
}
