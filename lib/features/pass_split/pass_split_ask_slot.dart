import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../split/split_offer_card.dart' show SplitOfferPop;
import 'open_pass_split.dart';
import 'pass_split_ask.dart';
import 'pass_split_card.dart';
import 'pass_split_providers.dart';
import 'pass_split_screen.dart';
import 'pass_split_words.dart';

/// One renewal's card on Home, coming and going as a split offer's does.
///
/// It pops in once it is built (Motion 13 tile 6). [leaving], its room
/// folds shut on `easeGlide` in `durationBase`, after the card has slid off
/// toward the start edge in `durationFast` when it [slidesOff], as Not this
/// time does (Motion 12 · Approve a request). With Reduce Motion on it
/// crossfades and nothing slides or waits.
///
/// Split it raises the split screen with last time's people in (Decided
/// 33). Not this time closes the ask on the server; when that fails the
/// card comes back and a problem toast has Retry.
class PassSplitAskSlot extends ConsumerStatefulWidget {
  const PassSplitAskSlot({
    super.key,
    required this.ask,
    required this.leaving,
    required this.slidesOff,
    required this.padding,
  });

  final PassSplitAsk ask;
  final bool leaving;
  final bool slidesOff;
  final EdgeInsetsGeometry padding;

  @override
  ConsumerState<PassSplitAskSlot> createState() => _PassSplitAskSlotState();
}

class _PassSplitAskSlotState extends ConsumerState<PassSplitAskSlot> {
  /// False for the first frame, so the card comes in rather than being
  /// there.
  bool _arrived = false;

  PassSplitAsk get _ask => widget.ask;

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
    final slides = widget.leaving && widget.slidesOff && plan.moves;
    return Unfold(
      open: !widget.leaving,
      foldAfter: slides ? AppDurations.durationFast : Duration.zero,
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
                    off: slides,
                    child: PassSplitCard(
                      eyebrow: strings.passSplitRenewed(
                        _ask,
                        today: today,
                        zone: zone,
                      ),
                      title: strings.passSplitAskTitle(_ask),
                      message: strings.passSplitAskLine(_ask),
                      onSplit: _split,
                      onNotThisTime: _notThisTime,
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }

  void _split() => unawaited(
    openPassSplit(
      context,
      PassSplitStart(
        groupId: _ask.groupId,
        chargeId: _ask.chargeId,
        plan: _ask.plan,
        amountCents: _ask.amountCents,
        personIds: _ask.lastPersonIds.isEmpty ? null : _ask.lastPersonIds,
      ),
    ),
  );

  Future<void> _notThisTime() async {
    final toasts = ToastHost.maybeOf(context);
    final strings = AppLocalizations.of(context);
    final problem = await ref
        .read(passSplitAnswersProvider.notifier)
        .notThisTime(_ask.chargeId);
    if (problem == null) return;
    toasts?.show(
      AppToastMessage.problem(
        strings.passSplitCloseFailed,
        onRetry: () {
          if (mounted) unawaited(_notThisTime());
        },
      ),
    );
  }
}

/// Slides [child] off toward the start edge and fades it while [off], on
/// `easeGlide` in `durationFast` (Motion 12 · Approve a request, a declined
/// request's `slideOut`), and back if [off] turns false.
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
