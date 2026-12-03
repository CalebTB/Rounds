import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/config/app_config.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/money_providers.dart';
import 'pay_links_fields.dart';
import 'pay_links_form.dart';

/// Your pay links, step 2 of 3 (MvpPay): "How do friends pay you back?",
/// Venmo, Cash App and Zelle, who can see them, and Continue pinned under
/// them (`PinnedActionBody`). Outside the tabs, with no tab bar. It is
/// pushed over Your profile by its Continue, and its back arrow returns
/// there.
///
/// Skip, in the top bar, pushes Join or start a group over it and saves
/// nothing. Continue saves what is filled in through the money repository,
/// then pushes Join or start; with nothing filled in it saves nothing, as
/// Skip. A save that fails says so in a problem toast with Retry, above
/// Continue, and everything typed stays. What is typed stays while Join or
/// start is over it, so its back arrow returns to it as it was.
class PayLinksScreen extends ConsumerStatefulWidget {
  const PayLinksScreen({super.key});

  @override
  ConsumerState<PayLinksScreen> createState() => _PayLinksScreenState();
}

class _PayLinksScreenState extends ConsumerState<PayLinksScreen> {
  final _form = PayLinksForm();

  /// Inside the toast host, so a toast can be shown from here.
  final _toastArea = GlobalKey();

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  ToastController? get _toasts {
    final area = _toastArea.currentContext;
    return area == null ? null : ToastHost.maybeOf(area);
  }

  void _toJoin() {
    _toasts?.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    context.go(AppRoutes.joinAfterProfile);
  }

  Future<void> _continue() async {
    if (_form.saving) return;
    if (_form.isEmpty) return _toJoin();
    _toasts?.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    final saved = await _form.save(ref.read(moneyRepositoryProvider));
    if (!mounted) return;
    if (!saved) {
      _toasts?.show(
        AppToastMessage.problem(
          AppLocalizations.of(context).payLinksSaveFailed,
          onRetry: _continue,
        ),
      );
      return;
    }
    final me = ref.read(currentPersonProvider)?.id;
    if (me != null) ref.invalidate(payLinksProvider(me));
    _toJoin();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final router = GoRouter.of(context);
    return Scaffold(
      body: AppScreen(
        topBar: AppTopBar.steps(
          step: 2,
          total: 3,
          onBack: router.canPop() ? router.pop : null,
          backTo: strings.profileName,
          skipLabel: strings.payLinksSkip,
          onSkip: _toJoin,
        ),
        body: PinnedActionBody(
          content: ListenableBuilder(
            listenable: _form,
            builder: (context, fields) => AbsorbPointer(
              key: _toastArea,
              absorbing: _form.saving,
              child: fields,
            ),
            child: _Fields(form: _form, onDone: _continue),
          ),
          action: ListenableBuilder(
            listenable: _form,
            builder: (context, _) => AppButton(
              label: strings.payLinksContinue,
              loadingLabel: strings.payLinksSaving,
              loading: _form.saving,
              onPressed: _continue,
            ),
          ),
        ),
      ),
    );
  }
}

/// The heading and its line, `space-2` apart, `space-3` under the bar and
/// `space-6` over the fields; the three fields; and, `space-3` under them
/// and `space-4` in from their edges, who can see them (MvpPay).
class _Fields extends StatelessWidget {
  const _Fields({required this.form, required this.onDone});

  final PayLinksForm form;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.space3,
            bottom: AppSpacing.space6,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.space2,
            children: [
              Semantics(
                header: true,
                child: WidestWordFits(
                  child: Text(
                    strings.payLinksTitle,
                    style: AppTextStyles.title1.copyWith(color: c.text),
                  ),
                ),
              ),
              Text(
                strings.payLinksNote(AppConfig.appName),
                style: AppTextStyles.body.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
        PayLinksFields(form: form, onDone: onDone),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space4,
            AppSpacing.space3,
            AppSpacing.space4,
            0,
          ),
          child: Text(
            strings.payLinksWhoSees,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ),
      ],
    );
  }
}
