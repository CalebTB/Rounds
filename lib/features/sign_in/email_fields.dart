import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'email_form.dart';
import 'sign_in_heading.dart';
import 'sign_in_kind.dart';

/// What scrolls on the Sign in and Log in screen: the heading for the way
/// in ([kind]), then the email field, typed on the phone's email keyboard
/// with the phone's own address suggestions.
///
/// Under the field, the error for an address that can't be one
/// (MvpEmailError, Motion 15), or, while Supabase is limiting sign-in, the
/// wait in `danger` with the ring left as it is, since the address isn't
/// what is wrong (MvpEmailLimit).
///
/// For Apple's reviewer's address, after Send code, the password field
/// comes under it, `space-3` below (decision 10). No board draws it; it is
/// the design system's text field, its letters hidden.
class EmailFields extends StatelessWidget {
  const EmailFields({
    super.key,
    required this.kind,
    required this.form,
    required this.limited,
    required this.email,
    required this.password,
    required this.passwordFocus,
    required this.onEmailChanged,
    required this.onPasswordChanged,
    required this.onSubmit,
  });

  final SignInKind kind;
  final EmailForm form;

  /// Whether Supabase's wait is still running.
  final bool limited;

  final TextEditingController email;
  final TextEditingController password;
  final FocusNode passwordFocus;
  final ValueChanged<String> onEmailChanged;
  final ValueChanged<String> onPasswordChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final passwordStep = form.step == EmailStep.password;
    final String? emailError;
    if (limited) {
      // Sprint 13: link.
      emailError = strings.signInTooManyTries;
    } else if (form.problem == EmailProblem.invalidEmail) {
      emailError = strings.signInInvalidEmail;
    } else {
      emailError = null;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        switch (kind) {
          SignInKind.signIn => SignInHeading(
            title: strings.signInTitle,
            // Sprint 13: link.
            note: strings.signInNote,
          ),
          SignInKind.logIn => SignInHeading(
            title: strings.logInTitle,
            // Sprint 13: link.
            note: strings.logInNote,
          ),
        },
        AppTextField(
          label: strings.signInEmailLabel,
          controller: email,
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: passwordStep
              ? TextInputAction.next
              : TextInputAction.send,
          autocorrect: false,
          enableSuggestions: false,
          errorText: emailError,
          errorIsValue: !limited,
          errorCount: form.tries,
          onChanged: onEmailChanged,
          onSubmitted: passwordStep ? null : (_) => onSubmit(),
          onEditingComplete: passwordStep ? passwordFocus.requestFocus : null,
        ),
        if (passwordStep)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space3),
            child: AppTextField(
              label: strings.signInPasswordLabel,
              controller: password,
              focusNode: passwordFocus,
              obscureText: true,
              keyboardType: TextInputType.visiblePassword,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              errorText: form.problem == EmailProblem.wrongPassword
                  ? strings.signInWrongPassword
                  : null,
              errorCount: form.tries,
              onChanged: onPasswordChanged,
              onSubmitted: (_) => onSubmit(),
            ),
          ),
      ],
    );
  }
}
