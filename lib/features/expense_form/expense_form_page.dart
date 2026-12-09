import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/ids/id_maker_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/expense.dart';
import '../money/money_providers.dart';
import '../money/money_repository.dart';
import '../pay_links/pay_links_form.dart';
import 'delete_expense_sheet.dart';
import 'expense_event_sheet.dart';
import 'expense_form.dart';
import 'expense_form_view.dart';
import 'first_cost_pay_links.dart';

/// The form under Add expense's top bar: the parts scroll at MvpExpenseNew's
/// `space-4` margins, and the main button is pinned under them, above the
/// keyboard too (`PinnedActionBody`), with its line under it.
///
/// Add expense stays grey until there is an amount, what it was for and an
/// event, with "Add an amount, what it was for and the event." under it
/// (MvpExpenseNewEmpty); with only the payer in it says to pick a friend.
/// Pressed, the first time with no pay links saved the pay links sheet
/// rises first (Motion 16's build notes). Then the button takes the loader
/// and "Adding expense" ("Add takes the loader"), and a cost that lands
/// gives the success haptic and calls [onSent]. One that doesn't get
/// through says so in a problem toast with Retry, above the button, and
/// everything stays.
///
/// Changing a cost, the button is Save changes, and the Delete expense row
/// asks first, then deletes it ([onDeleted]). A change or a delete the
/// server refuses because someone paid, the cost is gone or isn't theirs
/// calls [onClosed] with why, for the screen to close and say so.
class ExpenseFormPage extends ConsumerStatefulWidget {
  const ExpenseFormPage({
    super.key,
    required this.form,
    required this.groupId,
    required this.onSent,
    required this.onClosed,
    required this.onDeleted,
  });

  final ExpenseForm form;

  /// The group whose events the Event row offers.
  /// The group whose events the Event row picks from; null inside a
  /// one-off (Sprint 17), whose one event is filled in and stays.
  final String? groupId;
  final ValueChanged<Expense> onSent;
  final ValueChanged<MoneyFailureKind> onClosed;
  final VoidCallback onDeleted;

  @override
  ConsumerState<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends ConsumerState<ExpenseFormPage> {
  final _links = PayLinksForm();
  bool _deleting = false;

  /// Inside the toast host, so a toast can be shown from here.
  final _toastArea = GlobalKey();

  ExpenseForm get _form => widget.form;

  @override
  void initState() {
    super.initState();
    // Read the signed-in person's pay links now, so Add knows at once
    // whether to ask for them.
    final me = ref.read(currentPersonProvider)?.id;
    if (me != null && _form.isNew) {
      ref.listenManual(payLinksProvider(me), (_, _) {});
    }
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

  bool get _busy => _form.saving || _links.saving || _deleting;

  Future<void> _pickEvent() async {
    final groupId = widget.groupId;
    if (groupId == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final choice = await pickExpenseEvent(
      context,
      groupId: groupId,
      pickedId: _form.event?.id,
    );
    if (choice != null && choice.id != _form.event?.id) {
      _form.pickEvent(choice);
    }
  }

  Future<void> _send({bool retryLinks = false}) async {
    if (_busy || !_form.ready) return;
    _toasts?.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    final strings = AppLocalizations.of(context);
    if (_form.isNew) {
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
    }
    final outcome = await _form.send(
      ref.read(moneyRepositoryProvider),
      ref.read(idMakerProvider),
    );
    if (!mounted) return;
    switch (outcome) {
      case ExpenseSent(:final expense):
        unawaited(HapticFeedback.mediumImpact());
        widget.onSent(expense);
      case ExpenseNotSent(:final kind) when !_form.isNew && _closes(kind):
        widget.onClosed(kind);
      case ExpenseNotSent(:final kind):
        _toasts?.show(
          AppToastMessage.problem(
            _problem(strings, kind),
            onRetry: () => _send(retryLinks: false),
          ),
        );
      case ExpenseSendSkipped():
        break;
    }
  }

  /// Why the cost can no longer be changed here: the form closes.
  static bool _closes(MoneyFailureKind kind) =>
      kind == MoneyFailureKind.alreadyPaid ||
      kind == MoneyFailureKind.notFound ||
      kind == MoneyFailureKind.notPayer;

  String _problem(AppLocalizations strings, MoneyFailureKind kind) =>
      switch (kind) {
        MoneyFailureKind.cancelled ||
        MoneyFailureKind.polling ||
        MoneyFailureKind.notFound => strings.expenseFormEventClosed,
        _ when _form.isNew => strings.expenseFormAddFailed,
        _ => strings.expenseFormSaveFailed,
      };

  Future<void> _delete({bool asked = false}) async {
    final id = _form.expenseId;
    if (id == null || _busy) return;
    _toasts?.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    if (!asked && !await askToDeleteExpense(context)) return;
    if (!mounted) return;
    setState(() => _deleting = true);
    MoneyFailureKind? failed;
    try {
      await ref
          .read(moneyRepositoryProvider)
          .deleteExpense(id)
          .timeout(LoadingTiming.giveUpAfter);
    } on MoneyFailure catch (failure) {
      failed = failure.kind;
    } on TimeoutException {
      failed = MoneyFailureKind.offline;
    }
    if (!mounted) return;
    setState(() => _deleting = false);
    if (failed == null) return widget.onDeleted();
    if (_closes(failed)) return widget.onClosed(failed);
    _toasts?.show(
      AppToastMessage.problem(
        AppLocalizations.of(context).expenseFormDeleteFailed,
        onRetry: () => _delete(asked: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final busy = Listenable.merge([_form, _links]);
    return PinnedActionBody(
      margin: AppSpacing.space4,
      actionGap: AppSpacing.space3,
      // Inside the body's toast host, so toasts rise above the button.
      content: ListenableBuilder(
        listenable: busy,
        builder: (context, fields) =>
            AbsorbPointer(key: _toastArea, absorbing: _busy, child: fields),
        child: ExpenseFormView(
          form: _form,
          onPickEvent: widget.groupId == null ? null : _pickEvent,
          onDelete: _form.isNew ? null : _delete,
        ),
      ),
      action: ListenableBuilder(
        listenable: busy,
        builder: (context, _) => _Action(
          label: _form.isNew ? strings.expenseFormAdd : strings.expenseFormSave,
          workingLabel: _deleting
              ? strings.expenseFormDeleting
              : _form.isNew
              ? strings.expenseFormAdding
              : strings.expenseFormSaving,
          working: _busy,
          onPressed: _form.ready ? _send : null,
          line: !_form.complete
              ? strings.expenseFormAddHint
              : !_form.someoneElseIn
              ? strings.expenseFormSomeoneElseHint
              : _form.isNew
              ? strings.expenseFormAddNote
              : strings.expenseFormSaveNote,
        ),
      ),
    );
  }
}

/// The main button, then `space-2` under it its line in `caption` and
/// `text-muted` (MvpExpenseNew, MvpExpenseNewEmpty).
class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.workingLabel,
    required this.working,
    required this.onPressed,
    required this.line,
  });

  final String label;
  final String workingLabel;
  final bool working;
  final VoidCallback? onPressed;
  final String line;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        AppButton(
          label: label,
          loadingLabel: workingLabel,
          loading: working,
          onPressed: onPressed,
        ),
        Text(
          line,
          textAlign: TextAlign.center,
          style: AppTextStyles.caption.copyWith(
            color: context.colors.textMuted,
          ),
        ),
      ],
    );
  }
}
