import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/sign_in_landing.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../sign_in/sign_in_heading.dart';
import 'web_answers_code.dart';

/// "Answered an invite on the web?", its code step (Sprint 18, Builds
/// line 10): Check your email (MvpCode) with its own words, pushed over
/// the email step. No board draws it (the plan, Decided Dec 12).
///
/// The six boxes check the code by themselves at the sixth digit. A right
/// code turns them mint, and once the wave has been seen the step pops
/// with how many events came over, which the email step passes back to
/// Your profile. A wrong, expired or used code shakes the row (the server
/// says the same for each) and offers Send a new code; Use a different
/// email goes back. A check or a send that can't reach the server says so
/// in a problem toast with Retry.
class WebAnswersCodeScreen extends ConsumerStatefulWidget {
  const WebAnswersCodeScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<WebAnswersCodeScreen> createState() =>
      _WebAnswersCodeScreenState();
}

class _WebAnswersCodeScreenState extends ConsumerState<WebAnswersCodeScreen> {
  final _code = TextEditingController();
  final _focus = FocusNode();

  /// Inside the body's toast host, so a toast can be shown from here.
  final _toastArea = GlobalKey();

  var _status = CodeEntryStatus.entering;
  bool _tooMany = false;
  bool _sending = false;
  Timer? _done;

  ToastController? get _toasts {
    final area = _toastArea.currentContext;
    return area == null ? null : ToastHost.maybeOf(area);
  }

  WebAnswersCode get _codes => ref.read(webAnswersCodeProvider);

  @override
  void dispose() {
    _done?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _typed(String _) {
    _toasts?.hide();
    if (_status != CodeEntryStatus.entering) {
      setState(() => _status = CodeEntryStatus.entering);
    }
  }

  Future<void> _check(String code) async {
    final toasts = _toasts?..hide();
    setState(() => _status = CodeEntryStatus.checking);
    final checked = await _codes.check(widget.email, code);
    if (!mounted) return;
    switch (checked) {
      case WebAnswersClaimed(:final count):
        setState(() => _status = CodeEntryStatus.accepted);
        // As sign-in does: the mint wave is seen before the screen goes.
        _done = Timer(SignInLanding.shownFor, () {
          if (mounted) context.pop(count);
        });
      case WebCodeWrong():
      case WebCodeTooMany():
        setState(() {
          _status = CodeEntryStatus.wrong;
          _tooMany = checked is WebCodeTooMany;
        });
      case WebCodeUnreached():
        setState(() => _status = CodeEntryStatus.entering);
        toasts?.show(
          AppToastMessage.problem(
            AppLocalizations.of(context).codeCheckFailed,
            onRetry: () => _check(code),
          ),
        );
    }
  }

  Future<void> _sendNew() async {
    final toasts = _toasts?..hide();
    setState(() => _sending = true);
    final sent = await _codes.send(widget.email);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _tooMany = sent == WebCodeSent.tooManyCodes;
      if (sent == WebCodeSent.sent) _status = CodeEntryStatus.entering;
    });
    switch (sent) {
      case WebCodeSent.sent:
        _code.clear();
        _focus.requestFocus();
      case WebCodeSent.unreachable:
        toasts?.show(
          AppToastMessage.problem(
            AppLocalizations.of(context).webAnswersSendFailed,
            onRetry: _sendNew,
          ),
        );
      case WebCodeSent.invalidEmail:
      case WebCodeSent.tooManyCodes:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final wrong = _status == CodeEntryStatus.wrong;
    return Scaffold(
      body: AppScreen(
        topBar: AppTopBar.back(onBack: () => context.pop()),
        body: PinnedActionBody(
          content: Column(
            key: _toastArea,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SignInHeading(
                title: strings.codeTitle,
                note: strings.webAnswersCodeNote(widget.email),
                email: widget.email,
              ),
              AppCodeEntry(
                label: strings.codeLabel,
                status: _status,
                controller: _code,
                focusNode: _focus,
                autofocus: true,
                helperText: _tooMany
                    ? strings.webAnswersTooManyCodes
                    : strings.codeHelp,
                checkingText: strings.codeChecking,
                errorText: _tooMany
                    ? strings.webAnswersTooManyCodes
                    : strings.webAnswersCodeWrong,
                acceptedText: strings.webAnswersCodeAccepted,
                onChanged: _typed,
                onComplete: _check,
              ),
            ],
          ),
          action: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.space2,
            children: [
              if (wrong)
                AppButton(
                  label: strings.codeSendNew,
                  loadingLabel: strings.codeSendingNew,
                  loading: _sending,
                  tone: AppButtonTone.secondary,
                  onPressed: _sendNew,
                )
              else
                Center(
                  child: AppButton(
                    label: strings.codeSendNew,
                    loadingLabel: strings.codeSendingNew,
                    loading: _sending,
                    size: AppButtonSize.medium,
                    tone: AppButtonTone.ghost,
                    onPressed: _status == CodeEntryStatus.entering
                        ? _sendNew
                        : null,
                  ),
                ),
              Center(
                child: AppButton(
                  label: strings.codeUseDifferentEmail,
                  size: AppButtonSize.medium,
                  tone: AppButtonTone.quiet,
                  onPressed: () => context.pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
