import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/auth/sign_in_method.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'countdown.dart';
import 'email_controller.dart';
import 'email_fields.dart';
import 'email_form.dart';
import 'or_apple_sign_in.dart';
import 'sign_in_kind.dart';

/// Sign in (MvpEmail, MvpEmailError, MvpEmailLimit) and Log in (MvpLogin):
/// one screen with two headings, pushed over Welcome. The back chevron, or
/// the back swipe, returns to it.
///
/// Send link is pinned above the bottom safe area and the keyboard, and
/// can be pressed once something is typed. A code sent pushes Check your
/// email (Motion 10). While Supabase limits sign-in, the button counts
/// down, by the `Clock`, and can't be pressed (MvpEmailLimit). A send that
/// can't reach the server says so in a problem toast with Retry, above the
/// button, keeping what was typed; typing sends it away.
///
/// On Log in, on a phone that offers Apple (decision 2), "or" and Continue
/// with Apple come under Send link (MvpLogin); its failure toast shows
/// where Send link's does. Sign in, from Welcome or an invite, has none:
/// Welcome and the invite's Make your account sheet carry their own.
class EmailScreen extends ConsumerStatefulWidget {
  const EmailScreen({super.key, required this.kind, this.inviteCode});

  final SignInKind kind;

  /// The invite this sign-in is for (Sprint 13, MvpInviteEmail), or null.
  /// When set, Send goes on to Check your email over the invite link.
  final String? inviteCode;

  @override
  ConsumerState<EmailScreen> createState() => _EmailScreenState();
}

class _EmailScreenState extends ConsumerState<EmailScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();

  /// Inside the body's toast host, so a toast can be shown from here.
  final _toastArea = GlobalKey();

  ToastController? get _toasts {
    final area = _toastArea.currentContext;
    return area == null ? null : ToastHost.maybeOf(area);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final toasts = _toasts?..hide();
    final form = ref.read(emailFormProvider(widget.kind).notifier);
    final outcome = await form.submit();
    if (!mounted) return;
    final strings = AppLocalizations.of(context);
    switch (outcome) {
      case CodeOnItsWay(:final sent):
        final invite = widget.inviteCode;
        final code = invite != null
            ? AppRoutes.inviteLinkCode(invite)
            : switch (widget.kind) {
                SignInKind.signIn => AppRoutes.signInCode,
                SignInKind.logIn => AppRoutes.logInCode,
              };
        context.go(Uri(path: code, queryParameters: sent.query).toString());
      case EmailUnreached(:final step):
        toasts?.show(
          AppToastMessage.problem(switch (step) {
            EmailStep.code => strings.signInSendFailed,
            EmailStep.password => strings.signInPasswordFailed,
          }, onRetry: _submit),
        );
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = emailFormProvider(widget.kind);
    ref.listen(provider.select((form) => form.step), (_, step) {
      if (step == EmailStep.password) _passwordFocus.requestFocus();
    });
    ref.listen(
      provider.select((form) => (form.email, form.password)),
      (_, _) => _toasts?.hide(),
    );
    final form = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final apple =
        widget.kind == SignInKind.logIn &&
        ref.watch(signInMethodsProvider).contains(SignInMethod.apple);
    return Scaffold(
      body: AppScreen(
        topBar: AppTopBar.back(onBack: () => context.pop()),
        body: Countdown(
          until: form.waitUntil,
          builder: (context, left) => PinnedActionBody(
            content: EmailFields(
              key: _toastArea,
              kind: widget.kind,
              form: form,
              limited: left != null,
              email: _email,
              password: _password,
              passwordFocus: _passwordFocus,
              onEmailChanged: controller.emailChanged,
              onPasswordChanged: controller.passwordChanged,
              onSubmit: _submit,
            ),
            action: _withApple(
              _MainButton(form: form, left: left, onPressed: _submit),
              apple: apple,
            ),
          ),
        ),
      ),
    );
  }

  /// The main button, with Log in's way in with Apple under it when
  /// [apple].
  Widget _withApple(Widget main, {required bool apple}) {
    if (!apple) return main;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space2,
      children: [
        main,
        OrAppleSignIn(toasts: () => _toasts),
      ],
    );
  }
}

/// Send link, or Sign in on the password step; while Supabase's wait runs,
/// "Try again in 1:54", disabled (MvpEmailLimit).
class _MainButton extends StatelessWidget {
  const _MainButton({
    required this.form,
    required this.left,
    required this.onPressed,
  });

  final EmailForm form;
  final Duration? left;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final wait = left;
    if (wait != null) {
      return AppButton(
        label: strings.signInTryAgainIn(countdownWords(wait)),
        onPressed: null,
      );
    }
    final password = form.step == EmailStep.password;
    return AppButton(
      label: password ? strings.signInWithPassword : strings.signInSendCode,
      loadingLabel: password
          ? strings.signInSigningIn
          : strings.signInSendingCode,
      loading: form.working,
      onPressed: form.canSend ? onPressed : null,
    );
  }
}
