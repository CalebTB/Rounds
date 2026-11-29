import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/auth/sign_in_method.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Welcome's ways in, `space-2` apart (MvpWelcome): a large button for each
/// sign-in method the app config switches on (decision 2), Continue with
/// email first in coral; then Log in, quiet on the plum.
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space2,
      children: [
        for (final method in methods) _MethodButton(method: method),
        if (methods.contains(SignInMethod.email))
          Center(
            child: AppButton(
              label: strings.welcomeLogIn,
              size: AppButtonSize.medium,
              tone: AppButtonTone.onPlum,
              onPressed: () => context.go(AppRoutes.logIn),
            ),
          ),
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
    );
  }
}

/// One sign-in method's large button.
class _MethodButton extends StatelessWidget {
  const _MethodButton({required this.method});

  final SignInMethod method;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    switch (method) {
      case SignInMethod.email:
        return AppButton(
          label: strings.welcomeContinueWithEmail,
          tone: AppButtonTone.accent,
          onPressed: () => context.go(AppRoutes.signIn),
        );
      // Apple and Google have no way in yet, and their switches stay off
      // until they do (decision 2): their sprint wires the tap, and Apple's
      // must be Apple's own button (set 1's build notes).
      case SignInMethod.apple:
        return AppButton(
          label: strings.welcomeContinueWithApple,
          tone: AppButtonTone.surface,
          disabledKeepsTone: true,
          onPressed: null,
        );
      case SignInMethod.google:
        return AppButton(
          label: strings.welcomeContinueWithGoogle,
          tone: AppButtonTone.surface,
          disabledKeepsTone: true,
          onPressed: null,
        );
    }
  }
}
