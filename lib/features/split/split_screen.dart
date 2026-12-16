import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/expense.dart';
import '../money/money_providers.dart';
import 'came_person.dart';
import 'split_form.dart';
import 'split_from_message.dart';
import 'split_offers_controller.dart';
import 'split_page.dart';
import 'split_providers.dart';

/// Split the cost (V2CostSplit; money-1, Build 4): Cancel and "Split the
/// cost" in the top bar, the form, and the button pinned at the bottom.
/// It rises over the screen it was opened from with no tab bar, as Add
/// expense does (Motion 10).
///
/// It splits [eventId]'s cost among [came], the host and everyone who was
/// Going. Home's offer card passes its own list. Opened without one, as a
/// chat message's Split it may be (Chat piece 4), who came is read from
/// the host's offers; while that is read it shows a skeleton, and when it
/// fails or the event has no offer, the error state with Try again.
/// [amountCents] and [note] fill in the total and what it was for.
///
/// Split it opens it from your own chat message ([fromMessage],
/// V2ExpenseFromChat; Chat piece 4, Builds 4): the "From your message"
/// banner over the fields, and the message's people, "Going · 8" before
/// the event's day ends. A split that lands closes it back to the chat
/// with the cost's id, for its line.
///
/// A split that lands closes it, back where it was opened: the offer is
/// gone (the cost closed it on the server), and the Money tab and the
/// event's costs read again. Cancel closes it at once: nothing was sent.
class SplitScreen extends ConsumerStatefulWidget {
  const SplitScreen({
    super.key,
    required this.eventId,
    this.amountCents,
    this.note,
    this.came,
    this.fromMessage,
  });

  final String eventId;
  final int? amountCents;
  final String? note;

  /// Who came, the host first; null to read it from the host's offers.
  final List<CamePerson>? came;

  /// The chat message Split it opened it from, or null. Its people stand
  /// in for [came].
  final SplitFromMessage? fromMessage;

  @override
  ConsumerState<SplitScreen> createState() => _SplitScreenState();
}

class _SplitScreenState extends ConsumerState<SplitScreen> {
  SplitForm? _form;

  @override
  void dispose() {
    _form?.dispose();
    super.dispose();
  }

  /// Makes the form once who came is known. Reading again never refills
  /// it.
  SplitForm? _formFrom(String? me, List<CamePerson>? came) {
    if (_form != null) return _form;
    if (me == null || came == null) return null;
    return _form = SplitForm(
      eventId: widget.eventId,
      payerId: me,
      came: came,
      amountCents: widget.amountCents,
      note: widget.note,
    );
  }

  void _sent(Expense expense) {
    ref
      ..invalidate(moneyOverviewProvider)
      ..invalidate(eventCostsProvider(expense.eventId));
    ref.read(closedSplitOffersProvider.notifier).split(expense.eventId);
    _close(expense.id);
  }

  /// Closes it: with the new cost's id once one is split.
  void _close([String? expenseId]) {
    if (context.canPop()) {
      context.pop(expenseId);
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final me = ref.watch(currentPersonProvider)?.id;
    final message = widget.fromMessage;
    final given = message?.people ?? widget.came;
    final offers = given == null ? ref.watch(splitOffersProvider) : null;
    final came =
        given ??
        offers?.value
            ?.where((offer) => offer.eventId == widget.eventId)
            .firstOrNull
            ?.came;
    final form = _formFrom(me, came);
    return Scaffold(
      body: AppScreen(
        topBar: AppTopBar.form(title: strings.splitTitle, onCancel: _close),
        body: LoadView(
          hasContent: form != null,
          failed:
              form == null &&
              ((offers?.hasError ?? false) ||
                  (offers?.hasValue ?? false) && !(offers?.isLoading ?? false)),
          working: offers?.isLoading ?? false,
          content: (context) =>
              SplitPage(form: form!, onSent: _sent, fromMessage: message),
          loading: (_) => const Padding(
            padding: EdgeInsets.all(AppSpacing.space4),
            child: SkeletonList(rows: 4),
          ),
          failure: (context, {required onRetry, required retrying}) =>
              AppCenteredBody(
                child: ErrorState(
                  title: strings.splitLoadFailedTitle,
                  message: strings.splitLoadFailedMessage,
                  onRetry: onRetry,
                  retrying: retrying,
                ),
              ),
          onRetry: () => ref.invalidate(splitOffersProvider),
        ),
      ),
    );
  }
}
