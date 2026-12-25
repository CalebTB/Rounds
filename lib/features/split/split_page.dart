import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/config/limits_providers.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/ids/id_maker_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../expense_form/first_cost_pay_links.dart';
import '../money/expense.dart';
import '../money/money_providers.dart';
import '../money/money_repository.dart';
import '../money/money_words.dart';
import '../pay_links/pay_links_form.dart';
import 'split_form.dart';
import 'split_from_message.dart';
import 'split_people.dart';
import 'split_total_field.dart';

/// Split the cost under its top bar (V2CostSplit): "What it was for" and
/// "Total", `space-3` apart, then Who came, scrolling at `space-4`
/// margins, and the main button pinned under them, above the keyboard too
/// (`PinnedActionBody`), `space-3` above it.
///
/// The button reads "Split $120 among 8", everyone in counted, the host
/// too; grey until there is a total, what it was for and someone in
/// besides the host. A new count crossfades it (Motion 31). Pressed, the first time with no pay links saved the
/// pay links sheet rises first, as it does before a first cost on Add
/// expense. Then it takes the loader and "Splitting", and a cost that
/// lands gives the success haptic and calls [onSent]. One that doesn't
/// get through says so in a problem toast with Retry, above the button,
/// and everything stays. Offline, the offline banner opens above the
/// fields.
///
/// From a chat message ([fromMessage], V2ExpenseFromChat), the "From your
/// message" banner goes first, `space-2` under the top bar and `space-3`
/// over the fields, and the people read "Going" before the event's day
/// ends.
class SplitPage extends ConsumerStatefulWidget {
  const SplitPage({
    super.key,
    required this.form,
    required this.onSent,
    this.fromMessage,
  });

  final SplitForm form;
  final ValueChanged<Expense> onSent;

  /// The chat message Split it opened it from (Chat piece 4), or null.
  final SplitFromMessage? fromMessage;

  @override
  ConsumerState<SplitPage> createState() => _SplitPageState();
}

class _SplitPageState extends ConsumerState<SplitPage> {
  final _links = PayLinksForm();

  /// Inside the toast host, so a toast can be shown from here.
  final _toastArea = GlobalKey();

  SplitForm get _form => widget.form;

  @override
  void initState() {
    super.initState();
    // Read the host's pay links now, so the button knows at once whether
    // to ask for them.
    final me = ref.read(currentPersonProvider)?.id;
    if (me != null) ref.listenManual(payLinksProvider(me), (_, _) {});
  }

  @override
  void dispose() {
    _links.dispose();
    super.dispose();
  }

  ToastController? get _toasts {
    final area = _toastArea.currentContext;
    return area == null ? null : ToastHost.maybeOf(area);
  }

  bool get _busy => _form.saving || _links.saving;

  Future<void> _send({bool retryLinks = false}) async {
    if (_busy || !_form.ready) return;
    _toasts?.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    final strings = AppLocalizations.of(context);
    final step = await payLinksBeforeFirstCost(
      context,
      ref,
      _links,
      retrySave: retryLinks,
    );
    if (!mounted || step == PayLinksStep.stop) return;
    if (step == PayLinksStep.saveFailed) {
      _toasts?.show(
        AppToastMessage.problem(
          strings.payLinksSaveFailed,
          onRetry: () => _send(retryLinks: true),
        ),
      );
      return;
    }
    final outcome = await _form.send(
      ref.read(moneyRepositoryProvider),
      ref.read(idMakerProvider),
    );
    if (!mounted) return;
    switch (outcome) {
      case SplitSent(:final expense):
        unawaited(HapticFeedback.mediumImpact());
        widget.onSent(expense);
      case SplitNotSent(:final kind):
        _toasts?.show(
          AppToastMessage.problem(switch (kind) {
            MoneyFailureKind.cancelled ||
            MoneyFailureKind.polling ||
            MoneyFailureKind.notFound => strings.splitEventClosed,
            _ => strings.splitFailed,
          }, onRetry: _send),
        );
      case SplitSkipped():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final limits = ref.watch(moneyLimitsProvider).value;
    final online = ref.watch(isOnlineProvider).value ?? true;
    final busy = Listenable.merge([_form, _links]);
    final message = widget.fromMessage;
    return PinnedActionBody(
      margin: AppSpacing.space4,
      actionGap: AppSpacing.space3,
      contentTop: message == null ? AppSpacing.space3 : AppSpacing.space2,
      content: ListenableBuilder(
        listenable: busy,
        builder: (context, fields) =>
            AbsorbPointer(key: _toastArea, absorbing: _busy, child: fields),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Unfold(
              open: !online,
              child: const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.space3),
                child: OfflineBanner.offline(),
              ),
            ),
            if (message != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.space3),
                child: FromMessageBanner(text: message.text),
              ),
            AppTextField(
              label: strings.splitNoteLabel,
              controller: _form.note,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.sentences,
              maxLength: limits?.noteMaxLength,
              valueMovesLayout: false,
            ),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space3),
              child: SplitTotalField(
                cents: _form.cents,
                onChanged: (cents) => _form.cents = cents,
                maxCents: () =>
                    ref.read(moneyLimitsProvider).value?.amountMaxCents,
              ),
            ),
            ListenableBuilder(
              listenable: _form,
              builder: (context, _) =>
                  SplitPeople(form: _form, going: message?.going ?? false),
            ),
          ],
        ),
      ),
      action: ListenableBuilder(
        listenable: busy,
        // A new count crossfades the button, as Motion 31 draws it; a new
        // total only changes its words.
        builder: (context, _) => KeptSwitcher(
          duration: AppDurations.durationFast,
          switchInCurve: AppEasing.easeSettle,
          switchOutCurve: AppEasing.easeSettle,
          child: AppButton(
            key: ValueKey(_form.count),
            label: _form.cents == 0
                ? strings.splitButtonNoAmount(_form.count)
                : strings.splitButton(strings.amount(_form.cents), _form.count),
            loadingLabel: strings.splitWorking,
            loading: _busy,
            onPressed: _form.ready ? _send : null,
          ),
        ),
      ),
    );
  }
}
