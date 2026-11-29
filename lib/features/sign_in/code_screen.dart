import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/mail/mail_providers.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'code_actions.dart';
import 'code_check.dart';
import 'code_controller.dart';
import 'code_sent.dart';
import 'countdown.dart';
import 'sign_in_heading.dart';

/// Check your email (MvpCode, MvpCodeWrong, MvpCodeExpired; Motion 4 ·
/// Code entry), pushed over Sign in or Log in.
///
/// The six boxes take the code on the phone's own number keyboard, which
/// rises at once, and check it by themselves at the sixth digit. A right
/// code turns them mint and signs the person in; the setup gate takes over
/// once the wave is done (`SignInLanding`). A wrong one shakes the row and
/// offers Send a new code; an expired one empties the boxes and says so in
/// the heading. A new code can be asked for a minute after the last
/// (decision 7), counted down by the `Clock`.
///
/// The back chevron and Use a different email both return to the email.
/// A check or a send that can't reach the server, and a phone with no mail
/// app, say so in a problem toast with Retry, above the buttons.
class CodeScreen extends ConsumerStatefulWidget {
  const CodeScreen({super.key, required this.sent});

  final CodeSent sent;

  @override
  ConsumerState<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends ConsumerState<CodeScreen> {
  final _code = TextEditingController();
  final _focus = FocusNode();

  /// Inside the body's toast host, so a toast can be shown from here.
  final _toastArea = GlobalKey();

  ToastController? get _toasts {
    final area = _toastArea.currentContext;
    return area == null ? null : ToastHost.maybeOf(area);
  }

  CodeController get _controller =>
      ref.read(codeCheckProvider(widget.sent).notifier);

  @override
  void dispose() {
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _typed(String code) {
    _toasts?.hide();
    _controller.typed(code);
  }

  Future<void> _check(String code) async {
    final toasts = _toasts?..hide();
    final unreached = await _controller.check(code);
    if (!unreached || !mounted) return;
    toasts?.show(
      AppToastMessage.problem(
        AppLocalizations.of(context).codeCheckFailed,
        onRetry: () => _check(code),
      ),
    );
  }

  Future<void> _sendNew() async {
    final toasts = _toasts?..hide();
    final outcome = await _controller.resend();
    if (!mounted) return;
    switch (outcome) {
      case ResendOutcome.sent:
        _code.clear();
        // After the frame that takes the boxes out of their expired state,
        // when they can take the keyboard again.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _focus.requestFocus();
        });
      case ResendOutcome.waiting:
        break;
      case ResendOutcome.unreached:
        toasts?.show(
          AppToastMessage.problem(
            // Sprint 13: link.
            AppLocalizations.of(context).signInSendFailed,
            onRetry: _sendNew,
          ),
        );
    }
  }

  Future<void> _openMail() async {
    final toasts = _toasts?..hide();
    final opened = await ref.read(mailAppOpenerProvider).open();
    if (opened || !mounted) return;
    toasts?.show(
      AppToastMessage.problem(
        AppLocalizations.of(context).codeOpenMailAppFailed,
        onRetry: _openMail,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final check = ref.watch(codeCheckProvider(widget.sent));
    return Scaffold(
      body: AppScreen(
        topBar: AppTopBar.back(onBack: () => context.pop()),
        body: Countdown(
          until: check.resendAt,
          builder: (context, left) => PinnedActionBody(
            content: _CodeContent(
              key: _toastArea,
              email: widget.sent.email,
              check: check,
              left: left,
              code: _code,
              focus: _focus,
              onChanged: _typed,
              onComplete: _check,
            ),
            action: CodeActions(
              check: check,
              left: left,
              onOpenMail: _openMail,
              onSendNew: _sendNew,
              onDifferentEmail: () => context.pop(),
            ),
          ),
        ),
      ),
    );
  }
}

/// The heading, with the address in `body-strong`, then the boxes and the
/// line under them.
class _CodeContent extends StatelessWidget {
  const _CodeContent({
    super.key,
    required this.email,
    required this.check,
    required this.left,
    required this.code,
    required this.focus,
    required this.onChanged,
    required this.onComplete,
  });

  final String email;
  final CodeCheck check;
  final Duration? left;
  final TextEditingController code;
  final FocusNode focus;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onComplete;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final wait = left;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (check.expired)
          SignInHeading(
            title: strings.codeExpiredTitle,
            // Sprint 13: link.
            note: strings.codeExpiredNote(email),
            email: email,
          )
        else
          SignInHeading(
            title: strings.codeTitle,
            // Sprint 13: link.
            note: strings.codeNote(email),
            email: email,
          ),
        AppCodeEntry(
          label: strings.codeLabel,
          status: check.status,
          controller: code,
          focusNode: focus,
          autofocus: true,
          helperText: wait == null
              ? strings.codeHelp
              : '${strings.codeHelp} '
                    '${strings.codeResendIn(countdownWords(wait))}',
          checkingText: strings.codeChecking,
          errorText: check.tooManyTries
              // Sprint 13: link.
              ? strings.signInTooManyTries
              : strings.codeWrong,
          acceptedText: strings.codeAccepted,
          onChanged: onChanged,
          onComplete: onComplete,
        ),
      ],
    );
  }
}
