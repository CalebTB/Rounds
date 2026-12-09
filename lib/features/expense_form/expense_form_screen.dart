import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../circles/circles_providers.dart';
import '../crew/crew_providers.dart';
import '../events/events_providers.dart';
import '../money/expense.dart';
import '../money/money_providers.dart';
import '../money/money_repository.dart';
import 'close_expense_form.dart';
import 'expense_event_choice.dart';
import 'expense_form.dart';
import 'expense_form_page.dart';
import 'expense_form_skeleton.dart';
import 'expense_load.dart';
import 'split_person.dart';

/// Add expense (MvpExpenseNew, MvpExpenseNewEmpty, MvpExpenseEvent;
/// Motion 16): Cancel and "Add expense" in the top bar, the form, and Add
/// expense pinned at the bottom. It rises over the screen it was opened
/// from and hides the tab bar ("Add expense is a form with the tab bar
/// hidden"). Opened from an event ([eventId]) the event is filled in and
/// its members going are picked; otherwise the Event row opens Which
/// event?. A cost that lands closes it, back where it was opened, and the
/// Money tab and the event's costs read again.
///
/// With [expenseId] it changes that cost ("Change expense"): the same
/// form, filled in from it, with Save changes and Delete expense. Only its
/// payer can, and only until someone else pays (`Expense.locked`). Opened
/// on a cost that isn't theirs to change, or refused for that by the
/// server, it closes and the screen under it says why, with Retry. No
/// board draws this mode; it keeps to the form's own look.
///
/// While who can be in, the event or the cost is read it shows the form's
/// skeleton, and if that fails the error state with Try again. Cancel
/// closes it at once: nothing has been sent.
class ExpenseFormScreen extends ConsumerStatefulWidget {
  const ExpenseFormScreen({super.key, this.eventId, this.expenseId});

  /// The event to fill in, when opened from one.
  final String? eventId;

  /// The cost to change; null to add one.
  final String? expenseId;

  @override
  ConsumerState<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends ConsumerState<ExpenseFormScreen> {
  ExpenseForm? _form;
  bool _leaving = false;

  @override
  void dispose() {
    _form?.dispose();
    super.dispose();
  }

  /// Makes the form once everything it opens with is read, and keeps who
  /// can be in up to date after that. Reading again never refills it.
  ExpenseForm? _formFrom({required String? me, required ExpenseLoad load}) {
    final crew = load.crew;
    if (me == null || crew == null) return null;
    final circles = load.circles ?? const [];
    final form = _form;
    if (form != null) {
      final people = SplitPerson.everyone(
        crew,
        shares: load.expense?.shares ?? const [],
      );
      // Not while the screen is still being built: the form redraws parts
      // of it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        form
          ..people = people
          ..circles = circles;
        final changing = load.expense;
        if (changing != null && load.costCircleId != null) {
          form.eventIsForCircle(changing.eventId, load.costCircleId!);
        }
      });
      return form;
    }
    final changing = widget.expenseId;
    if (changing != null) {
      final expense = load.expense;
      if (expense == null) return null;
      if (expense.payerId != me || expense.locked) {
        _leaveSoon(
          expense.payerId != me
              ? MoneyFailureKind.notPayer
              : MoneyFailureKind.alreadyPaid,
        );
        return null;
      }
      return _form = ExpenseForm.changing(
        expense,
        people: SplitPerson.everyone(crew, shares: expense.shares),
        circles: circles,
        event: ExpenseEventChoice(
          id: expense.eventId,
          title: expense.eventTitle,
          goingIds: const [],
          circleId: load.costCircleId,
        ),
      );
    }
    final opened = widget.eventId;
    final detail = load.event;
    if (opened != null && detail == null) return null;
    return _form = ExpenseForm(
      payerId: me,
      people: SplitPerson.everyone(crew),
      circles: circles,
      event: detail == null || !ExpenseEventChoice.takesCosts(detail.event)
          ? null
          : ExpenseEventChoice.ofDetail(
              detail,
              crew,
              ref.read(phoneTimeZoneProvider),
              now: ref.read(clockProvider).now(),
            ),
    );
  }

  void _leaveSoon(MoneyFailureKind why) {
    if (_leaving) return;
    _leaving = true;
    // Not while the screen is still being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _closed(why);
    });
  }

  /// Closes the form over a cost it can no longer change, and says why on
  /// the screen under it, which reads the cost again.
  void _closed(MoneyFailureKind why) {
    _leaving = true;
    final id = widget.expenseId;
    final strings = AppLocalizations.of(context);
    final container = ProviderScope.containerOf(context);
    void reload() {
      container.invalidate(moneyOverviewProvider);
      if (id != null) container.invalidate(expenseProvider(id));
    }

    reload();
    closeExpenseForm(
      context,
      message: AppToastMessage.problem(switch (why) {
        MoneyFailureKind.alreadyPaid => strings.expenseFormAlreadyPaid,
        MoneyFailureKind.notPayer => strings.expenseFormNotYours,
        _ => strings.expenseFormGone,
      }, onRetry: reload),
    );
  }

  /// The cost landed: the Money tab and the event's costs read again, and
  /// the form closes back where it was opened.
  void _sent(Expense expense) {
    _leaving = true;
    _readAgain(expense.eventId);
    final id = widget.expenseId;
    if (id != null) ref.invalidate(expenseProvider(id));
    closeExpenseForm(context);
  }

  /// The cost is deleted: the form closes, and so does its Expense screen
  /// under it, back to Money or the event.
  void _deleted() {
    _leaving = true;
    final form = _form;
    if (form?.event case final event?) _readAgain(event.id);
    closeExpenseForm(
      context,
      deletedId: widget.expenseId,
      message: AppToastMessage.confirm(
        AppLocalizations.of(context).expenseFormDeleted,
      ),
    );
  }

  void _readAgain(String eventId) {
    ref
      ..invalidate(moneyOverviewProvider)
      ..invalidate(eventCostsProvider(eventId));
  }

  void _retry() {
    final groupId = ref.read(currentGroupIdProvider);
    if (groupId != null) {
      ref
        ..invalidate(crewGroupProvider(groupId))
        ..invalidate(groupCirclesProvider(groupId));
    }
    if (widget.eventId case final eventId?) {
      ref.invalidate(eventDetailProvider(eventId));
    }
    if (widget.expenseId case final expenseId?) {
      ref.invalidate(expenseProvider(expenseId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final me = ref.watch(currentPersonProvider)?.id;
    final groupId = ref.watch(currentGroupIdProvider);
    final load = ExpenseLoad.watch(
      ref,
      groupId: groupId,
      eventId: widget.eventId,
      expenseId: widget.expenseId,
    );
    final form = _formFrom(me: me, load: load);
    return Scaffold(
      body: AppScreen(
        topBar: AppTopBar.form(
          title: widget.expenseId == null
              ? strings.expenseFormNewTitle
              : strings.expenseFormChangeTitle,
          onCancel: () => closeExpenseForm(context),
        ),
        body: LoadView(
          hasContent: form != null && groupId != null,
          failed: load.failed && form == null && !_leaving,
          working: load.working,
          content: (context) => ExpenseFormPage(
            form: form!,
            groupId: groupId!,
            onSent: _sent,
            onClosed: _closed,
            onDeleted: _deleted,
          ),
          loading: (_) => const ExpenseFormSkeleton(),
          failure: (context, {required onRetry, required retrying}) =>
              AppCenteredBody(
                child: ErrorState(
                  title: strings.expenseFormLoadFailedTitle,
                  message: strings.expenseFormLoadFailedMessage,
                  onRetry: onRetry,
                  retrying: retrying,
                ),
              ),
          onRetry: _retry,
        ),
      ),
    );
  }
}
