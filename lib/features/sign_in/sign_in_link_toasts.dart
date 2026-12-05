import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/sign_in_failure.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'sign_in_link.dart';
import 'sign_in_link_words.dart';

/// Says on Welcome why the email's link didn't sign in (decision 28), in a
/// problem toast in the nearest `ToastHost`: one that has run out or was
/// used, whose Retry opens Log in for a new email; or one that couldn't be
/// checked, whose Retry tries it again. Only while Welcome is the screen
/// in front, as Check your email says it itself.
class SignInLinkToasts extends ConsumerWidget {
  const SignInLinkToasts({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(signInLinkProvider, (_, problem) {
      if (problem == null || !(ModalRoute.of(context)?.isCurrent ?? true)) {
        return;
      }
      final link = ref.read(signInLinkProvider.notifier)..seen();
      final strings = AppLocalizations.of(context);
      final expired = problem == SignInProblem.expiredCode;
      ToastHost.maybeOf(context)?.show(
        AppToastMessage.problem(
          expired
              ? strings.signInLinkExpired
              : signInLinkFailure(strings, problem),
          onRetry: expired
              ? () => context.go(AppRoutes.logIn)
              : () => unawaited(link.retry()),
        ),
      );
    });
    return child;
  }
}
