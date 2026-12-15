import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/freshness.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'split_offer.dart';
import 'split_offer_card.dart';
import 'split_offer_words.dart';
import 'split_offers_controller.dart';
import 'split_providers.dart';

/// The split offers' place in Home's list (V2CostOffer, above Coming up):
/// one card for each of the host's open offers on [groupId]'s events, and
/// on their one-offs, which have no Home of their own, the latest ended
/// first. Nothing stands in its place while they load, when the read
/// fails, or when there are none; with cards, [padding] is around them.
///
/// A card pops in as it arrives (Motion 13 tile 6: the coin's square
/// scales on `ease-pop` in `durationFast` while the card fades in), and
/// goes with the fast crossfade when Not this time or a split takes it
/// away. With Reduce Motion on it only fades. They are read again when
/// the app comes back to the front or the day turns.
class SplitOffersSlot extends ConsumerWidget {
  const SplitOffersSlot({
    super.key,
    required this.groupId,
    this.padding = EdgeInsets.zero,
  });

  final String groupId;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(freshnessProvider, (_, _) => ref.invalidate(splitOffersProvider));
    final offers = [
      for (final offer
          in ref.watch(splitOffersProvider).value ?? const <SplitOffer>[])
        if (offer.groupId == null || offer.groupId == groupId) offer,
    ];
    if (offers.isEmpty) return const SizedBox.shrink();
    final closed = ref.watch(closedSplitOffersProvider);
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, offer) in offers.indexed)
            _Slot(
              key: ValueKey(offer.eventId),
              offer: offer,
              shown: !closed.contains(offer.eventId),
              gap: i == 0 ? 0 : AppSpacing.space2,
            ),
        ],
      ),
    );
  }
}

/// One offer's card, popping in once it is built and fading away as
/// [shown] changes.
class _Slot extends ConsumerStatefulWidget {
  const _Slot({
    super.key,
    required this.offer,
    required this.shown,
    required this.gap,
  });

  final SplitOffer offer;
  final bool shown;
  final double gap;

  @override
  ConsumerState<_Slot> createState() => _SlotState();
}

class _SlotState extends ConsumerState<_Slot> {
  /// False for the first frame, so the card comes in rather than being
  /// there.
  bool _arrived = false;

  SplitOffer get offer => widget.offer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _arrived = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final zone = ref.watch(phoneTimeZoneProvider);
    final today = PhoneToday.of(ref.watch(clockProvider), zone).day;
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easePop,
    );
    return KeptSwitcher(
      duration: plan.duration,
      switchInCurve: plan.curve,
      switchOutCurve: AppEasing.easeSettle,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: plan.moves
            ? SplitOfferPop(scale: animation, child: child)
            : child,
      ),
      child: widget.shown && _arrived
          ? Padding(
              key: const ValueKey('card'),
              padding: EdgeInsets.only(top: widget.gap),
              child: SplitOfferCard(
                eyebrow: strings.splitOfferEyebrow(
                  offer,
                  today: today,
                  zone: zone,
                ),
                cameCount: offer.came.length,
                onSplit: () => unawaited(
                  context.push(AppRoutes.split(offer.eventId), extra: offer.came),
                ),
                onNotThisTime: _notThisTime,
              ),
            )
          : null,
    );
  }

  Future<void> _notThisTime() async {
    final toasts = ToastHost.maybeOf(context);
    final strings = AppLocalizations.of(context);
    final problem = await ref
        .read(closedSplitOffersProvider.notifier)
        .notThisTime(offer.eventId);
    if (problem == null) return;
    toasts?.show(
      AppToastMessage.problem(
        strings.splitOfferCloseFailed,
        onRetry: () {
          if (mounted) unawaited(_notThisTime());
        },
      ),
    );
  }
}
