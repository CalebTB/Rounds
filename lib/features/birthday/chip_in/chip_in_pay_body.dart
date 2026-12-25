import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/connectivity/connectivity_providers.dart';
import '../../../core/config/limits_providers.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../event_pay/pay_way_tiles.dart';
import '../../money/money_words.dart';
import '../../money/pay_link_actions.dart';
import '../../settle/paid_meet.dart';
import 'chip_in_amount_field.dart';
import 'chip_in_call.dart';
import 'chip_in_words.dart';
import 'data/chip_in_repository.dart';
import 'data/chip_in_repository_provider.dart';

/// What the pay sheet is doing.
enum _Stage { amount, marking, paid, undoing, takingBack }

/// The pay sheet's body (V2BdayChipInPay): Your amount; `space-4` under it
/// the organiser's ways to pay, Venmo and Cash App opening with the amount
/// filled in and Zelle copying the handle, as the money pay sheet's tiles
/// do (`PayWayTiles`); and Mark as paid. With no pay links, a line says so
/// in their place, and Mark as paid still works (Decided 4); the organiser
/// has neither (Builds 5). Once you have marked paid, Take back your $30
/// follows, as a ghost button.
///
/// Mark as paid takes the loader if it is slow, then the body crossfades
/// to the Paid state (Motion 6): the circles meet and the tick pops
/// (`PaidMeet`), "You're in for $30.", Done, and Undo, which crossfades
/// back and puts back what was there before. Offline, the ways and the
/// buttons are off. A write that doesn't go through says why in a problem
/// toast with Retry.
class ChipInPayBody extends ConsumerStatefulWidget {
  const ChipInPayBody({super.key, required this.chipIn});

  final ChipIn chipIn;

  @override
  ConsumerState<ChipInPayBody> createState() => _ChipInPayBodyState();
}

class _ChipInPayBodyState extends ConsumerState<ChipInPayBody> {
  late final _cents = ValueNotifier(widget.chipIn.yourCents ?? 0);
  _Stage _stage = _Stage.amount;

  /// True once a write has taken longer than the quiet wait: its button
  /// takes the loader.
  bool _slow = false;
  Timer? _quiet;

  /// What was marked when the Paid state showed, for its line.
  int _marked = 0;

  @override
  void dispose() {
    _quiet?.cancel();
    _cents.dispose();
    super.dispose();
  }

  Future<void> _write(
    _Stage working,
    Future<void> Function() write, {
    required _Stage done,
    required VoidCallback retry,
  }) async {
    if (_stage == working) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final toasts = ToastHost.maybeOf(context);
    toasts?.hide();
    setState(() {
      _stage = working;
      _slow = false;
    });
    _quiet = Timer(LoadingTiming.quietFor, () {
      if (mounted) setState(() => _slow = true);
    });
    final problem = await chipInCall(write);
    _quiet?.cancel();
    if (!mounted) return;
    if (problem != null) {
      setState(
        () => _stage = working == _Stage.undoing ? _Stage.paid : _Stage.amount,
      );
      final words = AppLocalizations.of(context).chipInProblemWords(problem);
      toasts?.show(AppToastMessage.problem(words, onRetry: retry));
      return;
    }
    if (done == _Stage.takingBack) return Navigator.of(context).pop();
    setState(() => _stage = done);
  }

  void _markPaid() {
    final cents = _cents.value;
    if (cents <= 0) return;
    _marked = cents;
    final id = widget.chipIn.id;
    unawaited(
      _write(
        _Stage.marking,
        () => ref.read(chipInRepositoryProvider).chipIn(id, cents),
        done: _Stage.paid,
        retry: _markPaid,
      ),
    );
  }

  /// Puts back what was there before Mark as paid: your earlier amount,
  /// or none.
  void _undo() {
    final before = widget.chipIn.yourCents;
    final id = widget.chipIn.id;
    final repository = ref.read(chipInRepositoryProvider);
    unawaited(
      _write(
        _Stage.undoing,
        () => before == null
            ? repository.undo(id)
            : repository.chipIn(id, before),
        done: _Stage.amount,
        retry: _undo,
      ),
    );
  }

  void _takeBack() {
    final id = widget.chipIn.id;
    unawaited(
      _write(
        _Stage.takingBack,
        () => ref.read(chipInRepositoryProvider).undo(id),
        done: _Stage.takingBack,
        retry: _takeBack,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final online = ref.watch(isOnlineProvider).value ?? true;
    final paid = _stage == _Stage.paid || _stage == _Stage.undoing;
    final plan = MotionPlan.fade;
    return KeptSwitcher(
      duration: plan.duration,
      switchInCurve: plan.curve,
      switchOutCurve: plan.curve,
      child: paid
          ? KeyedSubtree(
              key: const ValueKey(_Stage.paid),
              child: _paid(context, online),
            )
          : KeyedSubtree(
              key: const ValueKey(_Stage.amount),
              child: _amount(context, online),
            ),
    );
  }

  Widget _amount(BuildContext context, bool online) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final chipIn = widget.chipIn;
    final yours = chipIn.yourCents;
    final busy = _stage != _Stage.amount;
    final maxCents = ref.watch(moneyLimitsProvider).value?.amountMaxCents;
    return ValueListenableBuilder(
      valueListenable: _cents,
      builder: (context, cents, _) {
        final ways = chipIn.youOrganise
            ? const <PayWay>[]
            : _ways(context, cents, online && !busy);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space4,
          children: [
            ChipInAmountField(
              label: strings.chipInYourAmount,
              cents: _cents,
              maxCents: () => maxCents,
            ),
            if (!chipIn.youOrganise)
              if (ways.isEmpty)
                Text(
                  strings.chipInNoPayLinks(chipIn.organiserName),
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                )
              else
                PayWayTiles(label: strings.eventPayWays, ways: ways),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.space2,
              children: [
                AppButton(
                  label: strings.settleMarkPaid,
                  loadingLabel: strings.settleMarkingPaid,
                  loading: _stage == _Stage.marking && _slow,
                  onPressed: online && !busy && cents > 0 && cents != yours
                      ? _markPaid
                      : null,
                ),
                if (yours != null)
                  AppButton(
                    label: strings.chipInTakeBack(strings.amount(yours)),
                    loadingLabel: strings.chipInTakingBack,
                    loading: _stage == _Stage.takingBack && _slow,
                    size: AppButtonSize.medium,
                    tone: AppButtonTone.ghost,
                    onPressed: online && !busy ? _takeBack : null,
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  /// Venmo, Cash App and Zelle, each only when the organiser has it.
  List<PayWay> _ways(BuildContext context, int cents, bool on) {
    final strings = AppLocalizations.of(context);
    final links = widget.chipIn.payLinks;
    final name = widget.chipIn.organiserName;
    final filledIn = strings.amountWithCents(cents);
    final amount = cents > 0 ? cents : null;
    return [
      if (links.venmo != null)
        PayWay(
          mark: strings.eventPayVenmoMark,
          title: strings.eventPayVenmo,
          detail: strings.eventPayOpensWith(strings.settlePayVenmo, filledIn),
          onTap: on
              ? () => openPayLink(
                  context,
                  ref,
                  strings.settlePayVenmo,
                  links.venmoOpenLink(amount, strings.chipInVenmoNote),
                )
              : null,
        ),
      if (links.cashApp != null)
        PayWay(
          mark: strings.eventPayCashAppMark,
          title: strings.eventPayCashApp,
          detail: strings.eventPayOpensWith(strings.settlePayCashApp, filledIn),
          onTap: on
              ? () => openPayLink(
                  context,
                  ref,
                  strings.settlePayCashApp,
                  links.cashAppOpenLink(amount),
                )
              : null,
        ),
      if (links.zelle case final zelle?)
        PayWay(
          mark: strings.eventPayZelleMark,
          title: strings.eventPayZelle(name),
          detail: strings.eventPayZelleNote,
          onTap: on
              ? () => unawaited(
                  copyZelle(
                    context,
                    name: name,
                    handle: zelle,
                    amountCents: amount,
                  ),
                )
              : null,
        ),
    ];
  }

  /// The Paid state (Motion 6): the circles meet and the tick pops, the
  /// line in `callout` and `text-muted`, Done, and Undo.
  Widget _paid(BuildContext context, bool online) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space3,
      children: [
        const Center(child: PaidMeet()),
        Text(
          strings.chipInPaidLine(strings.amount(_marked)),
          textAlign: TextAlign.center,
          style: AppTextStyles.callout.copyWith(color: c.textMuted),
        ),
        AppButton(
          label: strings.settleDone,
          onPressed: _stage == _Stage.undoing
              ? null
              : () => Navigator.of(context).pop(),
        ),
        AppButton(
          label: strings.settleUndo,
          loadingLabel: strings.settleUndoing,
          loading: _stage == _Stage.undoing && _slow,
          size: AppButtonSize.medium,
          tone: AppButtonTone.ghost,
          onPressed: online && _stage == _Stage.paid ? _undo : null,
        ),
      ],
    );
  }
}
