import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/connectivity/connectivity_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../money/balance.dart';
import '../money/balance_side.dart';
import '../money/money_providers.dart';
import 'balance_tab.dart';
import 'balance_view.dart';
import 'live_balance.dart';
import 'mark_paid_controller.dart';
import 'settle_skeleton.dart';
import 'settle_words.dart';
import 'square_view.dart';

/// Builds one side's page once it has loaded: Settle up's or Owed to
/// you's. [onMark] marks it paid; [paid] says how that stands.
typedef BalancePageBuilder =
    Widget Function(
      BuildContext context,
      BalanceView view,
      MarkPaidState paid,
      VoidCallback onMark,
    );

/// What Settle up and Owed to you share: one side of the balance with one
/// person, pushed inside the tab it was opened from, keeping the tab bar,
/// its back button naming that tab (MvpSettle, "‹ Money").
///
/// It reads the unpaid shares between the two (`balanceItemsProvider`),
/// the overview for the person's name and when they were last nudged, the
/// crew for their colour, and for Settle up their pay links, and follows
/// money changes live while it shows (`liveBalanceProvider`,
/// `WhileShown`). Its first load shows the skeleton after the quiet wait,
/// and a failed one, or one still running after 10 seconds, the error
/// state with Try again (`LoadView`). Pull down to refresh.
///
/// Marked paid, the Paid state shows with Done and Undo (MvpSettlePaid,
/// Motion 6); Undo goes back to the page as it was. Once nothing is owed
/// on this side any more, marked on another phone or by the other person,
/// it says they're square rather than show an empty list. Each change of
/// view is the fast crossfade. A mark or an undo that didn't get through
/// says so in a problem toast with Retry.
///
/// Offline, a one-line banner sits under the top bar ([offlineDetail])
/// and the page turns its actions off.
class BalanceScreen extends ConsumerStatefulWidget {
  const BalanceScreen({
    super.key,
    required this.personId,
    required this.side,
    required this.failedTitle,
    required this.offlineDetail,
    required this.page,
  });

  final String personId;
  final BalanceSide side;
  final String failedTitle;
  final String offlineDetail;
  final BalancePageBuilder page;

  @override
  ConsumerState<BalanceScreen> createState() => _BalanceScreenState();
}

class _BalanceScreenState extends ConsumerState<BalanceScreen> {
  /// Their name as last read, kept for the Paid state once the overview
  /// no longer lists them.
  String? _name;

  String get _personId => widget.personId;
  BalanceKey get _key => (personId: _personId, side: widget.side);
  bool get _settling => widget.side == BalanceSide.youOwe;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final tab = BalanceTab.of(context);
    final items = ref.watch(balanceItemsProvider(_personId));
    final overview = ref.watch(moneyOverviewProvider);
    final groupId = ref.watch(currentGroupIdProvider);
    final crew = groupId == null ? null : ref.watch(crewGroupProvider(groupId));
    final links = _settling ? ref.watch(payLinksProvider(_personId)) : null;
    final paid = ref.watch(markPaidProvider(_key));
    final online = ref.watch(isOnlineProvider).value ?? true;

    final member = crew?.value?.member(_personId);
    final balance = overview.value?.balanceWith(_personId);
    final name = _name =
        balance?.name ??
        member?.firstName ??
        _payerName(overview.value?.activity) ??
        _name;
    final namesRead = !overview.isLoading && (crew == null || !crew.isLoading);
    final itemsFailed = items.hasError && !items.hasValue;
    final linksFailed = links != null && links.hasError && !links.hasValue;
    final failed = itemsFailed || linksFailed;
    final hasContent =
        items.hasValue &&
        (links?.hasValue ?? true) &&
        (name != null || namesRead);

    void back() {
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        context.go(tab.root);
      }
    }

    return WhileShown(
      listen: liveBalanceProvider(_personId),
      child: AppScreen(
        topBar: AppTopBar.pushed(parentTitle: tab.title(strings), onBack: back),
        body: LayoutBuilder(
          builder: (context, room) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // At the largest text on a small phone the banner scrolls in
              // its own room, as chat's does, so the page keeps some.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight:
                      room.maxHeight * ComponentAmounts.chatNoticesMaxShare,
                ),
                child: SingleChildScrollView(
                  child: Unfold(
                    open: !online,
                    child: ContentMargins(
                      child: Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.space2),
                        child: OfflineBanner.offline(
                          waiting: widget.offlineDetail,
                          oneLine: true,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: LoadView(
                  hasContent: hasContent,
                  failed: failed,
                  working: failed
                      ? (itemsFailed && items.isLoading) ||
                            (linksFailed && links.isLoading)
                      : items.isLoading || (links?.isLoading ?? false),
                  onRefresh: _refresh,
                  content: (context) {
                    final shown = name ?? strings.santaSomeoneWhoLeft;
                    final view = BalanceView(
                      personId: _personId,
                      name: shown,
                      color: member == null
                          ? AvatarColor.lavender
                          : AvatarColor.forJoinOrder(member.joinOrder),
                      items: [
                        for (final item in items.requireValue)
                          if (item.side == widget.side) item,
                      ],
                      nudgedAt: balance?.nudgedAt,
                      links: links?.value,
                      online: online,
                      tab: tab,
                    );
                    return _shown(context, view, paid, balance, back);
                  },
                  loading: (context) => const SettleSkeleton(),
                  failure: (context, {required onRetry, required retrying}) =>
                      AppCenteredBody(
                        child: ErrorState(
                          title: widget.failedTitle,
                          message: strings.settleLoadFailedMessage,
                          retrying: retrying,
                          onRetry: onRetry,
                        ),
                      ),
                  onRetry: () {
                    ref.invalidate(balanceItemsProvider(_personId));
                    ref.invalidate(moneyOverviewProvider);
                    if (_settling) ref.invalidate(payLinksProvider(_personId));
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The page, the Paid state or square, crossfading between them.
  Widget _shown(
    BuildContext context,
    BalanceView view,
    MarkPaidState paid,
    Balance? balance,
    VoidCallback back,
  ) {
    final strings = AppLocalizations.of(context);
    final mark = paid.mark;
    final other = widget.side == BalanceSide.youOwe
        ? BalanceSide.owedToYou
        : BalanceSide.youOwe;
    final otherSideOwed = (balance?.centsOn(other) ?? 0) > 0;
    final Widget shown;
    if (mark != null) {
      shown = SquareView(
        key: const ValueKey('paid'),
        title: strings.squareTitle(
          widget.side,
          view.name,
          otherSideOwed: otherSideOwed,
        ),
        line: strings.paidLine(mark, view.name),
        onDone: back,
        onUndo: _undo,
        canUndo: view.online,
        undoing: paid.undoing && paid.slow,
      );
    } else if (view.items.isEmpty) {
      shown = SquareView(
        key: const ValueKey('square'),
        title: strings.squareTitle(
          widget.side,
          view.name,
          otherSideOwed: otherSideOwed,
        ),
        line: _settling
            ? strings.settleNothingLine(view.name)
            : strings.owedNothingLine(view.name),
        onDone: back,
      );
    } else {
      shown = KeyedSubtree(
        key: const ValueKey('page'),
        child: widget.page(context, view, paid, _mark),
      );
    }
    final plan = MotionPlan.fade;
    return KeptSwitcher(
      duration: plan.duration,
      switchInCurve: plan.curve,
      switchOutCurve: plan.curve,
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: shown,
    );
  }

  /// The person's name from the costs they paid, when the overview no
  /// longer lists a balance with them.
  String? _payerName(List<ActivityItem>? activity) {
    for (final item in activity ?? const <ActivityItem>[]) {
      if (item.payerId == _personId) return item.payerName;
    }
    return null;
  }

  Future<void> _refresh() async {
    await Future.wait([
      ref.refresh(balanceItemsProvider(_personId).future),
      ref.refresh(moneyOverviewProvider.future),
      if (_settling) ref.refresh(payLinksProvider(_personId).future),
    ]);
  }

  void _mark() => unawaited(_run(mark: true));

  void _undo() => unawaited(_run(mark: false));

  Future<void> _run({required bool mark}) async {
    final strings = AppLocalizations.of(context);
    final toasts = ToastHost.maybeOf(context);
    final controller = ref.read(markPaidProvider(_key).notifier);
    final outcome = mark ? await controller.mark() : await controller.undo();
    if (outcome != PaidOutcome.failed || !mounted) return;
    toasts?.show(
      AppToastMessage.problem(
        mark ? strings.settleMarkFailed : strings.settleUndoFailed,
        onRetry: () {
          toasts.hide();
          if (mounted) unawaited(_run(mark: mark));
        },
      ),
    );
  }
}
