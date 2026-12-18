import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../sign_in/sign_in_heading.dart';
import 'web_answers_code.dart';

/// "Answered an invite on the web?", its email step (Sprint 18, Builds
/// line 10): Sign in's email screen (MvpEmail) with its own words, pushed
/// over Your profile. No board draws it (the plan, Decided Dec 12).
///
/// Send code emails a 6-digit code to the address the person kept their
/// answer with on the guest page, and pushes the code step. An address
/// that can't be one, or too many codes, says so under the field; a send
/// that can't reach the server says so in a problem toast with Retry.
///
/// Pops with how many events came over once the code step has claimed
/// them, or with nothing on the way back.
class WebAnswersEmailScreen extends ConsumerStatefulWidget {
  const WebAnswersEmailScreen({super.key});

  @override
  ConsumerState<WebAnswersEmailScreen> createState() =>
      _WebAnswersEmailScreenState();
}

class _WebAnswersEmailScreenState extends ConsumerState<WebAnswersEmailScreen> {
  final _email = TextEditingController();

  /// Inside the body's toast host, so a toast can be shown from here.
  final _toastArea = GlobalKey();

  bool _sending = false;
  WebCodeSent? _problem;
  int _tries = 0;

  ToastController? get _toasts {
    final area = _toastArea.currentContext;
    return area == null ? null : ToastHost.maybeOf(area);
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _changed(String _) {
    _toasts?.hide();
    setState(() => _problem = null);
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    if (_sending || email.isEmpty) return;
    final toasts = _toasts?..hide();
    setState(() => _sending = true);
    final sent = await ref.read(webAnswersCodeProvider).send(email);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _problem = sent == WebCodeSent.sent ? null : sent;
      if (_problem != null) _tries++;
    });
    switch (sent) {
      case WebCodeSent.sent:
        final count = await context.push<int>(
          Uri(
            path: AppRoutes.webAnswersCode,
            queryParameters: {AppRoutes.emailQuery: email},
          ).toString(),
        );
        if (count != null && mounted) context.pop(count);
      case WebCodeSent.unreachable:
        toasts?.show(
          AppToastMessage.problem(
            AppLocalizations.of(context).webAnswersSendFailed,
            onRetry: _send,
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
    final error = switch (_problem) {
      WebCodeSent.invalidEmail => strings.signInInvalidEmail,
      WebCodeSent.tooManyCodes => strings.webAnswersTooManyCodes,
      _ => null,
    };
    return Scaffold(
      body: AppScreen(
        topBar: AppTopBar.back(onBack: () => context.pop()),
        body: PinnedActionBody(
          content: Column(
            key: _toastArea,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SignInHeading(
                title: strings.webAnswersEmailTitle,
                note: strings.webAnswersEmailNote,
              ),
              AppTextField(
                label: strings.signInEmailLabel,
                controller: _email,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.send,
                autocorrect: false,
                enableSuggestions: false,
                errorText: error,
                errorIsValue: _problem == WebCodeSent.invalidEmail,
                errorCount: _tries,
                onChanged: _changed,
                onSubmitted: (_) => _send(),
              ),
            ],
          ),
          action: ListenableBuilder(
            listenable: _email,
            builder: (context, _) => AppButton(
              label: strings.webAnswersSendCode,
              loadingLabel: strings.webAnswersSendingCode,
              loading: _sending,
              onPressed: _email.text.trim().isEmpty ? null : _send,
            ),
          ),
        ),
      ),
    );
  }
}
