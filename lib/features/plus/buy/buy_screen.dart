import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/config/plus_buy_open.dart';
import '../../../core/navigation/under_the_form.dart';
import '../../../core/state/while_shown.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../crew/crew_group.dart';
import '../../crew/crew_providers.dart';
import '../pass/group_pass.dart';
import '../pass/pass_providers.dart';
import 'buy_controller.dart';
import 'buy_day.dart';
import 'buy_offer_view.dart';
import 'buy_outcome.dart';
import 'buy_pull.dart';
import 'buy_state.dart';
import 'thanks_view.dart';

/// Buy Rounds+ for one group (V2PlusBuy; plus-1 Part B), rising over the
/// tabs (`AppRoutes.plusBuy`), and the thank-you it turns into once Rounds+
/// is on (V2PlusThanks). It closes with a [BuyOutcome].
///
/// The one screen that says what Rounds+ brings (Caleb, Dec 27, 2026).
class BuyScreen extends ConsumerStatefulWidget {
  const BuyScreen({super.key, required this.groupId, this.toasts});

  final String groupId;

  /// Where it says Rounds+ is back on as it closes: the toasts of the
  /// screen that opened it, when that one covers the tabs and so has its
  /// own. Null says it in the tab under it.
  final ToastController? toasts;

  @override
  ConsumerState<BuyScreen> createState() => _BuyScreenState();
}

class _BuyScreenState extends ConsumerState<BuyScreen>
    with SingleTickerProviderStateMixin {
  late final BuyPull _pull = BuyPull(vsync: this, onClose: _close);
  late final PlusBuyOpen _open;
  final _screen = GlobalKey();
  final _offer = GlobalKey();
  final _sheet = GlobalKey();

  /// What the offer last showed, for while it fades out under the
  /// thank-you's words.
  BuyState? _offered;

  /// How tall the offer's plum was as the thank-you came.
  double _plum = 0;
  bool _offerGone = false;
  bool _leaving = false;
  bool _saidClosing = false;

  @override
  void initState() {
    super.initState();
    _open = ref.read(plusBuyOpenProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _open.opened(widget.groupId);
      unawaited(
        ref.read(buyControllerProvider(widget.groupId).notifier).start(),
      );
    });
  }

  @override
  void dispose() {
    // However it left: a sign-out takes it away with no pop.
    _sayClosing();
    _pull.dispose();
    super.dispose();
  }

  /// Once, as it starts to leave.
  void _sayClosing() {
    if (_saidClosing) return;
    _saidClosing = true;
    _open.closing(widget.groupId);
  }

  void _close() => _leave();

  /// Closes with what happened, then does [after] on the page under it.
  void _leave([void Function(GoRouter router)? after]) {
    if (_leaving || !mounted) return;
    final router = GoRouter.of(context);
    if (!router.canPop()) return;
    _leaving = true;
    final state = ref.read(buyControllerProvider(widget.groupId));
    router.pop(
      state.phase == BuyPhase.thanks
          ? BuyOutcome.bought
          : state.restored
          ? BuyOutcome.restored
          : BuyOutcome.nothing,
    );
    after?.call(router);
  }

  /// Opens a good first thing's page, on the tab under this screen.
  static void _go(GoRouter router, String Function(String tabRoot) page) {
    final path = page(UnderTheForm.tabRoot(router));
    if (UnderTheForm.tabsCovered(router)) {
      router.go(path);
    } else {
      unawaited(router.push(path));
    }
  }

  /// Before the frame that shows the thank-you: where the sheet is now, on
  /// this screen, however far it is scrolled or pulled.
  void _measurePlum() {
    final sheet = _sheet.currentContext?.findRenderObject();
    final screen = _screen.currentContext?.findRenderObject();
    if (sheet is! RenderBox || screen is! RenderBox) return;
    final top = sheet.localToGlobal(Offset.zero, ancestor: screen).dy;
    _plum = top.clamp(0.0, screen.size.height);
  }

  void _changed(BuyState? before, BuyState now) {
    if (now.restored && !(before?.restored ?? false)) {
      final group = ref.read(crewGroupProvider(widget.groupId)).value;
      final strings = AppLocalizations.of(context);
      _leave((router) {
        if (group == null) return;
        (widget.toasts ?? UnderTheForm.toasts(router))?.show(
          AppToastMessage.confirm(strings.plusBuyRestored(group.name)),
        );
      });
    }
    if (now.phase == BuyPhase.thanks && before?.phase != BuyPhase.thanks) {
      _measurePlum();
      _offered = before;
    }
  }

  /// Under the title.
  String? _line(BuyState state, CrewGroup? group, GroupPass? pass) {
    if (group == null) return null;
    final strings = AppLocalizations.of(context);
    final count = group.members.length;
    switch (state.phase) {
      case BuyPhase.taken:
        return strings.plusBuyWhoTaken(count, group.name);
      case BuyPhase.onlyIphone:
        return strings.plusBuyWhoOnlyIphone(count, group.name);
      case BuyPhase.selling ||
          BuyPhase.paying ||
          BuyPhase.slow ||
          BuyPhase.waiting ||
          BuyPhase.thanks:
        final ended = pass?.state == PassState.lapsed ? pass?.until : null;
        return ended == null
            ? strings.plusBuyWho(count, group.name)
            : strings.plusBuyWhoEnded(buyDay(context, ref, ended));
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.groupId;
    final controller = buyControllerProvider(id);
    ref.listen(controller, _changed);
    final state = ref.watch(controller);
    final buying = ref.read(controller.notifier);
    final group = ref.watch(crewGroupProvider(id)).value;
    final thanks = state.phase == BuyPhase.thanks;
    final offered = thanks ? _offered : state;
    final still = ReduceMotion.isOn(context);

    final offer = offered == null || _offerGone
        ? null
        : KeyedSubtree(
            key: _offer,
            child: _FadesOut(
              leaving: thanks,
              onGone: () => setState(() => _offerGone = true),
              child: BuyOfferView(
                state: offered,
                line: _line(
                  offered,
                  group,
                  ref.watch(groupPassProvider(id)).value,
                ),
                groupName: group?.name,
                pull: _pull,
                sheetKey: _sheet,
                bare: thanks && !still,
                actions: (
                  close: _close,
                  restore: buying.restore,
                  pick: buying.pick,
                  buy: buying.buy,
                  tryAgain: buying.askPrices,
                ),
              ),
            ),
          );

    return PopScope<Object?>(
      onPopInvokedWithResult: (popped, _) {
        if (popped) _sayClosing();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemBars.onPlum,
        child: WhileShown(
          listen: liveGroupPassProvider(id),
          child: BuyPulled(
            pull: _pull,
            child: Material(
              key: _screen,
              color: context.colors.bg,
              child: ToastHost(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (thanks)
                      ThanksView(
                        groupId: id,
                        group: group,
                        myId: ref.watch(currentPersonProvider)?.id,
                        growsFrom: _plum,
                        pull: _pull,
                        onClose: _close,
                        onGo: (page) => _leave((router) => _go(router, page)),
                      ),
                    ?offer,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [child] as it is, until [leaving]: then it fades out over
/// `duration-fast`, takes no more taps, and says when it has gone.
class _FadesOut extends StatefulWidget {
  const _FadesOut({
    required this.leaving,
    required this.onGone,
    required this.child,
  });

  final bool leaving;
  final VoidCallback onGone;
  final Widget child;

  @override
  State<_FadesOut> createState() => _FadesOutState();
}

class _FadesOutState extends State<_FadesOut>
    with SingleTickerProviderStateMixin {
  late final AnimationController _out =
      AnimationController(
        vsync: this,
        duration: AppDurations.durationFast,
        animationBehavior: ReduceMotion.behavior,
      )..addStatusListener((status) {
        if (status.isCompleted) widget.onGone();
      });
  late final Animation<double> _shown = _out.drive(
    Tween<double>(
      begin: 1,
      end: 0,
    ).chain(CurveTween(curve: AppEasing.easeSettle)),
  );

  @override
  void didUpdateWidget(_FadesOut oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.leaving && !oldWidget.leaving) _out.forward();
  }

  @override
  void dispose() {
    _out.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: widget.leaving,
    child: ExcludeSemantics(
      excluding: widget.leaving,
      child: FadeTransition(opacity: _shown, child: widget.child),
    ),
  );
}
