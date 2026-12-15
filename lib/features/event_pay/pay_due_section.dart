import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/connectivity/connectivity_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/balance_side.dart';
import '../money/money_providers.dart';
import '../money/money_words.dart';
import '../money/pay_link_actions.dart';
import '../money/pay_links.dart';
import '../settle/mark_paid_controller.dart';
import '../settle/paid_meet.dart';
import '../settle/run_mark_paid.dart';
import '../settle/settle_words.dart';
import 'event_dues.dart';
import 'event_pay_words.dart';
import 'pay_way_tiles.dart';

/// One person's part of the pay sheet (V2CostPay): with [heading], their
/// name and what you owe them; each cost on its own line when there is
/// more than one ([listCosts]); the ways to pay them, `space-4` under;
/// and Mark as paid, `space-4` under those.
///
/// Pay with Venmo and Pay with Cash App open the app with the amount and
/// the costs' notes filled in; Copy Zelle copies the handle (as Settle up
/// does, `pay_link_actions.dart`). A link they haven't set is left out;
/// with none, the line Settle up shows says to pay their own way. Offline,
/// all of them are off.
///
/// Mark as paid is Settle up's (`markPaidProvider`), run in the sheet's
/// scope, this one event (`MoneyScope.event`), so it marks only this
/// event's shares (Motion 6): the button takes the loader if it's slow,
/// then the part crossfades to the Paid state, the circles meeting and
/// the tick popping (`PaidMeet`) over the line Settle up's Paid state
/// shows and Undo, which crossfades back.
class PayDueSection extends ConsumerWidget {
  const PayDueSection({
    super.key,
    required this.due,
    required this.name,
    required this.eventId,
    this.heading = false,
    this.listCosts = false,
  });

  final EventDue due;

  /// The payer's first name.
  final String name;
  final String eventId;
  final bool heading;
  final bool listCosts;

  BalanceKey get _key => (personId: due.payerId, side: BalanceSide.youOwe);

  Future<void> _run(BuildContext context, WidgetRef ref, bool mark) async {
    await runMarkPaid(context, ref, _key, mark: mark);
    // The Costs card behind reads "Paid", or what is owed again.
    if (context.mounted) ref.invalidate(eventCostsProvider(eventId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paid = ref.watch(markPaidProvider(_key));
    final online = ref.watch(isOnlineProvider).value ?? true;
    final mark = paid.mark;
    final plan = MotionPlan.fade;
    return KeptSwitcher(
      duration: plan.duration,
      switchInCurve: plan.curve,
      switchOutCurve: plan.curve,
      child: mark == null
          ? KeyedSubtree(
              key: const ValueKey('owed'),
              child: _owed(context, ref, paid, online),
            )
          : KeyedSubtree(
              key: const ValueKey('paid'),
              child: _Paid(
                line: AppLocalizations.of(context).paidLine(mark, name),
                undoing: paid.undoing && paid.slow,
                onUndo: online
                    ? () => unawaited(_run(context, ref, false))
                    : null,
              ),
            ),
    );
  }

  Widget _owed(
    BuildContext context,
    WidgetRef ref,
    MarkPaidState paid,
    bool online,
  ) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final links =
        ref.watch(payLinksProvider(due.payerId)).value ?? const PayLinks.none();
    final cents = due.cents;
    final ways = _ways(context, ref, links, online);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space4,
      children: [
        if (heading || listCosts)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (heading)
                Semantics(
                  header: true,
                  child: Text(
                    strings.eventPayPersonHeading(
                      name,
                      strings.amountWithCents(cents),
                    ),
                    style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                  ),
                ),
              if (listCosts)
                for (final share in due.shares)
                  Text(
                    strings.eventPayCostLine(
                      share.cost.note,
                      strings.amountWithCents(share.cents),
                    ),
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
            ],
          ),
        if (ways.isEmpty)
          Text(
            strings.settleCaption(links, cents, name),
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          )
        else
          PayWayTiles(label: strings.eventPayWays, ways: ways),
        AppButton(
          label: strings.settleMarkPaid,
          loadingLabel: strings.settleMarkingPaid,
          loading: paid.marking && paid.slow,
          onPressed: online ? () => unawaited(_run(context, ref, true)) : null,
        ),
      ],
    );
  }

  /// Venmo, Cash App and Zelle, each only when [links] has it.
  List<PayWay> _ways(
    BuildContext context,
    WidgetRef ref,
    PayLinks links,
    bool online,
  ) {
    final strings = AppLocalizations.of(context);
    final cents = due.cents;
    final filledIn = strings.amountWithCents(cents);
    return [
      if (links.venmo != null)
        PayWay(
          mark: strings.eventPayVenmoMark,
          title: strings.eventPayVenmo,
          detail: strings.eventPayOpensWith(strings.settlePayVenmo, filledIn),
          onTap: online
              ? () => openPayLink(
                  context,
                  ref,
                  strings.settlePayVenmo,
                  links.venmoOpenLink(cents, strings.payNoteFor(due)),
                )
              : null,
        ),
      if (links.cashApp != null)
        PayWay(
          mark: strings.eventPayCashAppMark,
          title: strings.eventPayCashApp,
          detail: strings.eventPayOpensWith(strings.settlePayCashApp, filledIn),
          onTap: online
              ? () => openPayLink(
                  context,
                  ref,
                  strings.settlePayCashApp,
                  links.cashAppOpenLink(cents),
                )
              : null,
        ),
      if (links.zelle case final zelle?)
        PayWay(
          mark: strings.eventPayZelleMark,
          title: strings.eventPayZelle(name),
          detail: strings.eventPayZelleNote,
          onTap: online
              ? () => unawaited(
                  copyZelle(
                    context,
                    name: name,
                    handle: zelle,
                    amountCents: cents,
                  ),
                )
              : null,
        ),
    ];
  }
}

/// The Paid state in the sheet (Motion 6): the circles meet and the tick
/// pops, the line Settle up's Paid state shows under it in `callout` and
/// `text-muted`, and Undo.
class _Paid extends StatelessWidget {
  const _Paid({
    required this.line,
    required this.undoing,
    required this.onUndo,
  });

  final String line;
  final bool undoing;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space3,
      children: [
        const Center(child: PaidMeet()),
        Text(
          line,
          textAlign: TextAlign.center,
          style: AppTextStyles.callout.copyWith(color: c.textMuted),
        ),
        AppButton(
          label: strings.settleUndo,
          loadingLabel: strings.settleUndoing,
          loading: undoing,
          size: AppButtonSize.medium,
          tone: AppButtonTone.ghost,
          onPressed: onUndo,
        ),
      ],
    );
  }
}
