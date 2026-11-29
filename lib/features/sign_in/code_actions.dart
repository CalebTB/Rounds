import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'code_check.dart';
import 'countdown.dart';

/// The buttons pinned under Check your email, `space-2` apart, with Use a
/// different email last, quiet, in every state:
///
/// - waiting for the code (MvpCode): Open mail app, and once the resend
///   wait is over, Send a new code, quiet, above Use a different email;
/// - a wrong code (MvpCodeWrong): Send a new code in Open mail app's
///   place, fading in as it does on Motion 4;
/// - expired (MvpCodeExpired): Send a new code in primary.
///
/// While a new code can't be sent yet, Send a new code is disabled and
/// counts down instead (MvpEmailLimit's "Try again in 1:54").
class CodeActions extends StatelessWidget {
  const CodeActions({
    super.key,
    required this.check,
    required this.left,
    required this.onOpenMail,
    required this.onSendNew,
    required this.onDifferentEmail,
  });

  final CodeCheck check;

  /// What is left of the resend wait, or null once a new code can go.
  final Duration? left;
  final VoidCallback onOpenMail;
  final VoidCallback onSendNew;
  final VoidCallback onDifferentEmail;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final wrong = check.status == CodeEntryStatus.wrong;
    final Widget main;
    if (check.expired) {
      main = _sendNew(strings, AppButtonTone.primary);
    } else if (wrong) {
      main = _sendNew(strings, AppButtonTone.secondary);
    } else {
      main = AppButton(
        key: const ValueKey('mail'),
        label: strings.codeOpenMailApp,
        icon: AppIcons.mail,
        tone: AppButtonTone.secondary,
        onPressed: onOpenMail,
      );
    }
    final quietResend =
        !check.expired && !wrong && (left == null || check.sending);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space2,
      children: [
        KeptSwitcher(
          duration: AppDurations.durationFast,
          switchInCurve: MotionPlan.fade.curve,
          switchOutCurve: MotionPlan.fade.curve,
          child: main,
        ),
        if (quietResend)
          Center(
            child: AppButton(
              label: strings.codeSendNew,
              loadingLabel: strings.codeSendingNew,
              loading: check.sending,
              size: AppButtonSize.medium,
              tone: AppButtonTone.ghost,
              onPressed: onSendNew,
            ),
          ),
        Center(
          child: AppButton(
            label: strings.codeUseDifferentEmail,
            size: AppButtonSize.medium,
            tone: AppButtonTone.quiet,
            onPressed: onDifferentEmail,
          ),
        ),
      ],
    );
  }

  /// Send a new code, large, in [tone]; or counting down, disabled.
  Widget _sendNew(AppLocalizations strings, AppButtonTone tone) {
    final wait = left;
    if (wait != null && !check.sending) {
      return AppButton(
        key: const ValueKey('wait'),
        label: strings.signInTryAgainIn(countdownWords(wait)),
        onPressed: null,
      );
    }
    return AppButton(
      key: ValueKey(('send', tone)),
      label: strings.codeSendNew,
      loadingLabel: strings.codeSendingNew,
      loading: check.sending,
      tone: tone,
      onPressed: onSendNew,
    );
  }
}
