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
import '../money/expense.dart';
import '../money/money_providers.dart';
import 'costs_words.dart';
import 'event_tab.dart';
import 'live_event_costs.dart';
import 'open_event_cost.dart';

/// The Costs card on the event page (MvpEvent, MvpEventCancelled), under
/// the Chat card, `space-3` above it: "Costs" in `headline`, the cost
/// under it in `footnote` and `text-muted` on one line ending in "…"
/// ("Groceries $96 · your share $16", or the cost alone when you aren't
/// in it), and the chevron. The whole card opens the cost's Expense
/// screen (`AppRoutes.expenseOn`) in the tab the page is in, and when it
/// closes the card reads again.
///
/// With several costs, newest first, each has its line, with its own
/// chevron, at least `tap-min` tall, and opens its own Expense screen;
/// the board draws one.
///
/// It shows only while the event has a cost: with none, and while its
/// costs first load or when they can't load, nothing stands in the page's
/// place. It reads its own (`eventCostsProvider`), and while it shows the
/// costs are heard live (`liveEventCostsProvider`, `WhileShown`): a new
/// cost, a change or a payment shows with no pull down. A re-read that
/// fails keeps what showed.
///
/// Inside a one-off it is a way to its Money tab instead (`_ToMoney`).
class EventCostsCard extends ConsumerWidget {
  const EventCostsCard({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final costs = ref.watch(eventCostsProvider(eventId)).value;
    final personId = ref.watch(currentPersonProvider)?.id;
    if (EventTab.of(context) == EventTab.oneOff) {
      return WhileShown(
        listen: liveEventCostsProvider(eventId),
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space3),
          child: _ToMoney(cost: costs?.firstOrNull, personId: personId),
        ),
      );
    }
    return WhileShown(
      listen: liveEventCostsProvider(eventId),
      child: costs == null || costs.isEmpty
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space3),
              child: costs.length == 1
                  ? _OneCost(cost: costs.single, personId: personId)
                  : _SeveralCosts(costs: costs, personId: personId),
            ),
    );
  }
}

/// The board's card: the heading and the one cost's line, the chevron at
/// its end, and the whole card a tap.
class _OneCost extends StatelessWidget {
  const _OneCost({required this.cost, required this.personId});

  final Expense cost;
  final String? personId;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return AppCard(
      kind: AppCardKind.section,
      onTap: () => unawaited(
        openEventCost(context, eventId: cost.eventId, expenseId: cost.id),
      ),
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
                  strings.costsLine(cost, personId: personId),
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

/// The heading, then one line per cost, each its own tap with its own
/// chevron.
class _SeveralCosts extends StatelessWidget {
  const _SeveralCosts({required this.costs, required this.personId});

  final List<Expense> costs;
  final String? personId;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return AppCard(
      kind: AppCardKind.section,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const _Heading(),
          for (final cost in costs)
            Pressable(
              key: ValueKey(cost.id),
              onTap: () => unawaited(
                openEventCost(
                  context,
                  eventId: cost.eventId,
                  expenseId: cost.id,
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
                child: Row(
                  spacing: AppSpacing.space3,
                  children: [
                    Expanded(
                      child: OneLineText(
                        strings.costsLine(cost, personId: personId),
                        style: AppTextStyles.footnote.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                    ),
                    const AppRowChevron(),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Inside a one-off (V2OneOffInside, Sprint 17): the card always shows,
/// its line the newest cost, or "Nothing to split yet" with none, and the
/// whole card switches to the Money tab.
class _ToMoney extends StatelessWidget {
  const _ToMoney({required this.cost, required this.personId});

  final Expense? cost;
  final String? personId;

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
                      ? strings.oneOffCostsNone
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
