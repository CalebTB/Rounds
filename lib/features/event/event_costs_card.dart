import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/tab_switch.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../event_pay/event_dues.dart';
import '../event_pay/event_pay_sheet.dart';
import '../money/expense.dart';
import '../money/money_crew.dart';
import '../money/money_providers.dart';
import '../money/money_words.dart';
import 'costs_words.dart';
import 'event_tab.dart';
import 'live_event_costs.dart';
import 'open_event_cost.dart';

/// The Costs card on the event page (MvpEvent, MvpEventCancelled), under
/// the Chat card, `space-3` above it: "Costs" in `headline`, the cost
/// under it in `footnote` and `text-muted` on one line ending in "…", and
/// the chevron.
///
/// The line is where the signed-in person stands on the cost (money-1,
/// `CostsWords.costsRowLine`): "Turkey and groceries $120 · you owe
/// Jordan $15" (V2CostPay), "… · Paid", for the one who paid it
/// "Groceries $96 · 2 haven't paid" (V2NudgeEvent), or the cost alone. A
/// cost they owe a share of opens the pay sheet (`showEventPaySheet`);
/// any other opens its Expense screen (`AppRoutes.expenseOn`) in the tab
/// the page is in. When either closes the card reads again.
///
/// With several costs, newest first, each has its line, with its own
/// chevron, at least `tap-min` tall, and its own tap. Owing on more than
/// one of them, a line over them reads the total, "You owe $27 in all",
/// and opens the pay sheet, which lists each.
///
/// With no cost yet and the host's estimate ([costPerHeadCents]) it reads
/// "About $15 each · Jordan's estimate" (V2CostEvent) to everyone who
/// sees the event, with no chevron: there is nothing to open yet. With
/// neither, and while its costs first load or when they can't load,
/// nothing stands in the page's place. It reads its own
/// (`eventCostsProvider`), and while it shows the costs are heard live
/// (`liveEventCostsProvider`, `WhileShown`): a new cost, a change or a
/// payment shows with no pull down. A re-read that fails keeps what
/// showed. Payers are named from the crew money screens use
/// (`moneyCrewOf`); a line that names one waits for it.
///
/// Inside a one-off it is a way to its Money tab instead (`_ToMoney`).
class EventCostsCard extends ConsumerWidget {
  const EventCostsCard({
    super.key,
    required this.eventId,
    this.costPerHeadCents,
    this.hosting = false,
    this.hostName,
  });

  final String eventId;

  /// The host's estimate per person, or null for none.
  final int? costPerHeadCents;

  /// Whether the signed-in person hosts it: the estimate is "your
  /// estimate".
  final bool hosting;

  /// The host's first name, or null once they left.
  final String? hostName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final costs = ref.watch(eventCostsProvider(eventId)).value;
    final personId = ref.watch(currentPersonProvider)?.id;
    final estimate = switch (costPerHeadCents) {
      final cents? => strings.costsEstimate(
        cents,
        hosting: hosting,
        hostName: hostName,
      ),
      null => null,
    };
    if (EventTab.of(context) == EventTab.oneOff) {
      return WhileShown(
        listen: liveEventCostsProvider(eventId),
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space3),
          child: _ToMoney(
            cost: costs?.firstOrNull,
            personId: personId,
            estimate: estimate,
          ),
        ),
      );
    }
    final crewOf = moneyCrewOf(ref.watch(moneyScopeProvider));
    final crew = crewOf == null ? null : ref.watch(crewOf).value;
    // A line naming its payer waits for the crew, so it never reads
    // "Someone" for a moment.
    final waiting =
        crew == null &&
        (costs ?? const <Expense>[]).any(
          (cost) => CostStanding.of(cost, personId) is YouOwe,
        );
    String? nameOf(String id) => crew?.member(id)?.firstName;
    final Widget card;
    if (costs == null || waiting) {
      card = const SizedBox.shrink();
    } else if (costs.isEmpty) {
      card = estimate == null
          ? const SizedBox.shrink()
          : _padded(_Estimate(line: estimate));
    } else {
      card = _padded(
        costs.length == 1
            ? _OneCost(cost: costs.single, personId: personId, nameOf: nameOf)
            : _SeveralCosts(costs: costs, personId: personId, nameOf: nameOf),
      );
    }
    return WhileShown(listen: liveEventCostsProvider(eventId), child: card);
  }

  static Widget _padded(Widget child) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.space3),
    child: child,
  );
}

/// Opens what a tap on [cost]'s line opens: the pay sheet while
/// [personId] owes a share of it, its Expense screen otherwise.
void _openCost(BuildContext context, Expense cost, String? personId) {
  if (CostStanding.of(cost, personId) is YouOwe) {
    unawaited(showEventPaySheet(context, eventId: cost.eventId));
  } else {
    unawaited(
      openEventCost(context, eventId: cost.eventId, expenseId: cost.id),
    );
  }
}

/// The board's card: the heading and the one cost's line, the chevron at
/// its end, and the whole card a tap.
class _OneCost extends StatelessWidget {
  const _OneCost({
    required this.cost,
    required this.personId,
    required this.nameOf,
  });

  final Expense cost;
  final String? personId;
  final String? Function(String) nameOf;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AppCard(
      kind: AppCardKind.section,
      onTap: () => _openCost(context, cost, personId),
      child: _HeadedLine(
        line: strings.costsRowLine(
          cost,
          personId: personId,
          payerName: nameOf(cost.payerId),
        ),
      ),
    );
  }
}

/// Before any cost: the heading and the host's estimate, with no tap.
class _Estimate extends StatelessWidget {
  const _Estimate({required this.line});

  final String line;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      kind: AppCardKind.section,
      child: _HeadedLine(line: line, chevron: false),
    );
  }
}

/// The heading over one `footnote` line ending in "…", and the chevron.
class _HeadedLine extends StatelessWidget {
  const _HeadedLine({required this.line, this.chevron = true});

  final String line;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      spacing: AppSpacing.space3,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const _Heading(),
              OneLineText(
                line,
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
        if (chevron) const AppRowChevron(),
      ],
    );
  }
}

/// The heading, then, owing on more than one cost, the total; then one
/// line per cost, each its own tap with its own chevron.
class _SeveralCosts extends StatelessWidget {
  const _SeveralCosts({
    required this.costs,
    required this.personId,
    required this.nameOf,
  });

  final List<Expense> costs;
  final String? personId;
  final String? Function(String) nameOf;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final dues = eventDues(costs, personId);
    final owedShares = dues.fold(0, (sum, due) => sum + due.shares.length);
    final owed = dues.fold(0, (sum, due) => sum + due.cents);
    return AppCard(
      kind: AppCardKind.section,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const _Heading(),
          if (owedShares > 1)
            _CostLine(
              key: const ValueKey('owed'),
              line: strings.costsYouOweTotal(strings.amount(owed)),
              onTap: () => unawaited(
                showEventPaySheet(context, eventId: costs.first.eventId),
              ),
            ),
          for (final cost in costs)
            _CostLine(
              key: ValueKey(cost.id),
              line: strings.costsRowLine(
                cost,
                personId: personId,
                payerName: nameOf(cost.payerId),
              ),
              onTap: () => _openCost(context, cost, personId),
            ),
        ],
      ),
    );
  }
}

/// One line of several: at least `tap-min` tall, its chevron at its end.
class _CostLine extends StatelessWidget {
  const _CostLine({super.key, required this.line, required this.onTap});

  final String line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            Expanded(
              child: OneLineText(
                line,
                style: AppTextStyles.footnote.copyWith(
                  color: context.colors.textMuted,
                ),
              ),
            ),
            const AppRowChevron(),
          ],
        ),
      ),
    );
  }
}

/// Inside a one-off (V2OneOffInside, Sprint 17): the card always shows,
/// its line the newest cost, or with none the host's [estimate] (money-1)
/// or "Nothing to split yet", and the whole card switches to the Money
/// tab.
class _ToMoney extends StatelessWidget {
  const _ToMoney({
    required this.cost,
    required this.personId,
    required this.estimate,
  });

  final Expense? cost;
  final String? personId;
  final String? estimate;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final shown = cost;
    return AppCard(
      kind: AppCardKind.section,
      onTap: () => TabSwitch.of(context).open(AppRoutes.oneOffMoney),
      child: Row(
        spacing: AppSpacing.space3,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const _Heading(),
                OneLineText(
                  shown == null
                      ? estimate ?? strings.oneOffCostsNone
                      : strings.costsLine(shown, personId: personId),
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
          const AppRowChevron(),
        ],
      ),
    );
  }
}

/// "Costs" in `headline`.
class _Heading extends StatelessWidget {
  const _Heading();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        AppLocalizations.of(context).costsCardTitle,
        style: AppTextStyles.headline.copyWith(color: context.colors.text),
      ),
    );
  }
}
