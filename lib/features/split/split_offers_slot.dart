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
/// scales on `ease-pop` in `durationFast` while the card fades in). It
/// leaves as a join request does (Motion 12 · Approve a request; Caleb,
/// Dec 14, 2026), and the cards and Coming up under it glide up into its
/// room rather than jump:
/// - Not this time: the card slides off toward the start edge and fades
///   on `easeGlide` in `durationFast`, as a declined request does; then
///   its room folds shut on `easeGlide` in `durationBase`.
/// - A split: the card folds away the same way, as an approved request
///   does, once Split the cost has closed (`durationBase`, Motion 10's
///   Back) and Home is in view again.
/// - Gone from the host's offers for any other reason (a cost added from
///   another phone, its three days over): it folds away at once.
///
/// With Reduce Motion on nothing slides, grows or waits: the card goes
/// with the fast crossfade and its room with it (`Unfold`). They are read
/// again when the app comes back to the front or the day turns.
class SplitOffersSlot extends ConsumerStatefulWidget {
  const SplitOffersSlot({
    super.key,
    required this.groupId,
    this.padding = EdgeInsets.zero,
  });

  final String groupId;
  final EdgeInsets padding;

  @override
  ConsumerState<SplitOffersSlot> createState() => _SplitOffersSlotState();
}

/// One card in the list: its offer, and how it is leaving, if it is.
class _Row {
  _Row(this.offer);

  SplitOffer offer;

  /// Null while it shows. Leaving, how; [folding] for one gone from the
  /// offers with no exit of this phone's.
  SplitOfferExit? exit;
  bool folding = false;

  /// Folded away while its offer is still read (Not this time, before the
  /// offers are read again): it takes no room, and goes with the offer.
  bool folded = false;

  /// Counts its leavings, so a card brought back (Not this time failed)
  /// isn't dropped by the leaving before.
  int run = 0;

  bool get leaving => exit != null || folding;
  String get id => offer.eventId;
}

class _SplitOffersSlotState extends ConsumerState<SplitOffersSlot> {
  /// The cards, those leaving kept where they were until their room has
  /// folded.
  var _rows = <_Row>[];
  var _offerIds = <String>{};
  final _timers = <Timer>[];

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      freshnessProvider,
      (_, _) => ref.invalidate(splitOffersProvider),
    );
    final offers = [
      for (final offer
          in ref.watch(splitOffersProvider).value ?? const <SplitOffer>[])
        if (offer.groupId == null || offer.groupId == widget.groupId) offer,
    ];
    _rows = _merge(offers, ref.watch(closedSplitOffersProvider));
    if (_rows.isEmpty) return const SizedBox.shrink();
    final padding = widget.padding;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, row) in _rows.indexed)
          _Slot(
            key: ValueKey(row.id),
            offer: row.offer,
            exit: row.exit,
            leaving: row.leaving,
            // The gap above each card folds with it, and so does the
            // padding with the last one.
            padding: EdgeInsetsDirectional.only(
              start: padding.left,
              end: padding.right,
              top: i == 0 ? padding.top : AppSpacing.space2,
              bottom: i == _rows.length - 1 ? padding.bottom : 0,
            ),
          ),
      ],
    );
  }

  /// The cards now: one for each offer, in its order, and each that has
  /// gone from the offers kept after the card that was above it while it
  /// leaves.
  List<_Row> _merge(
    List<SplitOffer> offers,
    Map<String, SplitOfferExit> closed,
  ) {
    _offerIds = {for (final offer in offers) offer.eventId};
    final was = {for (final row in _rows) row.id: row};
    final now = <_Row>[];
    for (final offer in offers) {
      final row = (was[offer.eventId] ?? _Row(offer))..offer = offer;
      final exit = closed[offer.eventId];
      if (exit == null) {
        if (row.leaving) row.run++;
        row
          ..exit = null
          ..folding = false
          ..folded = false;
      } else if (row.exit != exit) {
        row.exit = exit;
        _dropLater(row, _waitFor(exit));
      }
      now.add(row);
    }
    final kept = {for (final row in now) row.id};
    for (var i = 0; i < _rows.length; i++) {
      final row = _rows[i];
      if (kept.contains(row.id) || row.folded) continue;
      final above = i == 0 ? -1 : now.indexOf(_rows[i - 1]);
      now.insert(above + 1, row);
      if (row.leaving) continue;
      row.folding = true;
      _dropLater(row, Duration.zero);
    }
    return now;
  }

  /// How long a card waits before its room folds: the slide's length for
  /// Not this time, Split the cost's Back for a split.
  Duration _waitFor(SplitOfferExit exit) {
    if (ReduceMotion.isOn(context)) return Duration.zero;
    return switch (exit) {
      SplitOfferExit.notThisTime => AppDurations.durationFast,
      SplitOfferExit.split => AppDurations.durationBase,
    };
  }

  /// Drops [row] once its room has folded, unless it came back meanwhile.
  void _dropLater(_Row row, Duration wait) {
    final run = ++row.run;
    _timers.add(
      Timer(wait + AppDurations.durationBase, () {
        if (!mounted || row.run != run || !row.leaving) return;
        if (_offerIds.contains(row.id)) {
          row.folded = true;
          return;
        }
        setState(() => _rows.remove(row));
      }),
    );
  }
}

/// One offer's card, popping in once it is built and leaving as [exit]
/// says.
class _Slot extends ConsumerStatefulWidget {
  const _Slot({
    super.key,
    required this.offer,
    required this.exit,
    required this.leaving,
    required this.padding,
  });

  final SplitOffer offer;
  final SplitOfferExit? exit;
  final bool leaving;
  final EdgeInsetsGeometry padding;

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
    final waits = plan.moves && widget.exit != null;
    return Unfold(
      open: !widget.leaving,
      foldAfter: !waits
          ? Duration.zero
          : switch (widget.exit!) {
              SplitOfferExit.notThisTime => AppDurations.durationFast,
              SplitOfferExit.split => AppDurations.durationBase,
            },
      heightCurve: AppEasing.easeGlide,
      child: Padding(
        padding: widget.padding,
        child: IgnorePointer(
          ignoring: widget.leaving,
          child: KeptSwitcher(
            duration: plan.duration,
            switchInCurve: plan.curve,
            switchOutCurve: AppEasing.easeSettle,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: plan.moves
                  ? SplitOfferPop(scale: animation, child: child)
                  : child,
            ),
            child: _arrived
                ? _SlideOff(
                    key: const ValueKey('card'),
                    off:
                        plan.moves && widget.exit == SplitOfferExit.notThisTime,
                    child: SplitOfferCard(
                      eyebrow: strings.splitOfferEyebrow(
                        offer,
                        today: today,
                        zone: zone,
                      ),
                      cameCount: offer.came.length,
                      onSplit: () => unawaited(
                        context.push(
                          AppRoutes.split(offer.eventId),
                          extra: offer.came,
                        ),
                      ),
                      onNotThisTime: _notThisTime,
                    ),
                  )
                : null,
          ),
        ),
      ),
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

/// Slides [child] off toward the start edge and fades it while [off], on
/// `easeGlide` in `durationFast` (Motion 12 · Approve a request, a
/// declined request's `slideOut`), and back if [off] turns false.
class _SlideOff extends StatelessWidget {
  const _SlideOff({super.key, required this.off, required this.child});

  final bool off;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final toStart = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    return KeptTween<double>(
      tween: Tween(end: off ? 1 : 0),
      duration: AppDurations.durationFast,
      curve: AppEasing.easeGlide,
      child: child,
      builder: (context, t, child) => FractionalTranslation(
        translation: Offset(SplitAmounts.offerSlideOff * t * toStart, 0),
        child: Opacity(opacity: (1 - t).clamp(0.0, 1.0), child: child),
      ),
    );
  }
}
