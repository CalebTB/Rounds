import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/limits_providers.dart';
import '../../../core/config/santa_limits.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../crew/crew_providers.dart';
import '../data/santa_failure.dart';
import '../models/santa_detail.dart';
import '../models/santa_pair.dart';
import '../state/santa_controller.dart';
import '../widgets/drawing_names.dart';
import 'add_pair_sheet.dart';
import 'draw_confirm_sheet.dart';
import 'draw_section.dart';
import 'gift_limit_section.dart';
import 'pairs_section.dart';
import 'santa_draw_stage.dart';
import 'santa_host_people.dart';
import 'santa_host_words.dart';
import 'whos_in_section.dart';

/// Host setup (MvpSantaHost), for the host before names are drawn: the
/// gift limit, the pairs who can't draw each other, who's in, and Draw
/// names, `space-5` between the groups and `space-4` above the button. A
/// column with no scroll of its own: the Secret Santa screen puts it at
/// the top of its content, with its side margins, and the host's own "Are
/// you in?" and wish list under it (Sprint 3, decision 8).
///
/// Names and faces come from the group (`crewGroupProvider`), the gift
/// limit's largest and the fewest a draw takes from `santaLimitsProvider`,
/// and every change goes through `SantaController`. While one saves,
/// whatever would conflict with it can't be tapped.
///
/// Draw names asks first (MvpSantaDraw). Then the setup fades and Motion
/// 24 · Drawing names plays while the server draws, with
/// `santaDrawPlayingProvider` set so the screen waits for it. Drawn, the
/// ring closes and the screen moves on to the drawn state. Otherwise the
/// setup comes back: pairs that leave no way to draw say so under the
/// pairs, and any other problem is a toast.
class SantaHostSetup extends ConsumerStatefulWidget {
  const SantaHostSetup({super.key, required this.detail});

  final SantaDetail detail;

  @override
  ConsumerState<SantaHostSetup> createState() => _SantaHostSetupState();
}

class _SantaHostSetupState extends ConsumerState<SantaHostSetup> {
  /// The draw on screen: its number, for a fresh ring each time, the faces
  /// on it, and the server's answer once it came.
  int _drawTurn = 0;
  bool _drawing = false;
  List<AvatarPerson> _ring = const [];
  DrawOutcome? _outcome;
  SantaProblem? _drawProblem;

  /// The pairs when the server last said they leave no way to draw, and
  /// how many draws it has said so for.
  Set<SantaPair>? _impossiblePairs;
  int _impossibleCount = 0;

  String get _eventId => widget.detail.eventId;

  SantaController get _santa =>
      ref.read(santaControllerProvider(_eventId).notifier);

  @override
  Widget build(BuildContext context) {
    final detail = widget.detail;
    final strings = AppLocalizations.of(context);
    final crew = ref.watch(crewGroupProvider(detail.groupId)).value;
    final limits = ref.watch(santaLimitsProvider).value;
    final work = ref.watch(santaControllerProvider(_eventId));
    // Kept alive for the screen while the ring plays.
    ref.watch(santaDrawPlayingProvider(_eventId));
    final people = SantaHostPeople(
      crew: crew,
      personId: detail.personId,
      strings: strings,
    );
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    return KeptSwitcher(
      duration: plan.duration,
      switchInCurve: plan.curve,
      switchOutCurve: plan.curve,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.topCenter,
        children: [...previous, ?current],
      ),
      child: _drawing
          ? DrawingNames(
              key: ValueKey(('drawing', _drawTurn)),
              people: _ring,
              outcome: _outcome,
              onSettled: _settled,
            )
          : _setup(detail, people, limits, work),
    );
  }

  Widget _setup(
    SantaDetail detail,
    SantaHostPeople people,
    SantaLimits? limits,
    SantaWork? work,
  ) {
    final minPeople = limits?.minPeople;
    final free = work == null || work == SantaWork.savingWish;
    final giftFree = free || work == SantaWork.changingPairs;
    final pairsFree = free || work == SantaWork.settingGiftLimit;
    final joined = detail.joinedIds;
    final enough = minPeople == null
        ? joined.isNotEmpty
        : joined.length >= minPeople;
    final was = _impossiblePairs;
    final stillImpossible =
        was != null && detail.pairs.toSet().containsAll(was);
    return Column(
      key: const ValueKey('setup'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        GiftLimitSection(
          savedDollars: detail.budgetDollars,
          maxDollars: limits?.budgetMaxDollars,
          enabled: giftFree,
          onSave: _santa.setGiftLimit,
          onProblem: (problem, retry) =>
              _toast(SantaHostChange.giftLimit, problem, retry),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space5),
          child: PairsSection(
            pairs: detail.pairs,
            people: people,
            onRemove: pairsFree
                ? (pair) => _changePair(pair, add: false)
                : null,
            onAdd: pairsFree ? () => _pickPair(detail, people) : null,
            impossible: stillImpossible
                ? AppLocalizations.of(context).santaHostPairsImpossible
                : null,
            impossibleCount: _impossibleCount,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space5),
          child: WhosInSection(
            joinedIds: joined,
            unansweredIds: detail.unansweredIds,
            people: people,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space4),
          child: DrawSection(
            minPeople: minPeople,
            onDraw: free && enough ? () => _askAndDraw(detail, people) : null,
          ),
        ),
      ],
    );
  }

  Future<void> _pickPair(SantaDetail detail, SantaHostPeople people) async {
    final pair = await pickPair(
      context,
      inIds: detail.joinedIds,
      taken: detail.pairs.toSet(),
      people: people,
    );
    if (pair == null || !mounted) return;
    await _changePair(pair, add: true);
  }

  Future<void> _changePair(SantaPair pair, {required bool add}) async {
    final santa = _santa;
    final problem = add
        ? await santa.addPair(pair)
        : await santa.removePair(pair);
    if (problem == null || !mounted) return;
    _toast(
      add ? SantaHostChange.addPair : SantaHostChange.removePair,
      problem,
      () => unawaited(_changePair(pair, add: add)),
    );
  }

  Future<void> _askAndDraw(SantaDetail detail, SantaHostPeople people) async {
    final draw = await askToDraw(context, people: detail.joinedIds.length);
    if (!draw || !mounted) return;
    _ring = [for (final id in detail.joinedIds) people.faceOf(id)];
    await _draw();
  }

  Future<void> _draw() async {
    final santa = _santa;
    ref.read(santaDrawPlayingProvider(_eventId).notifier).start();
    setState(() {
      _drawTurn++;
      _drawing = true;
      _outcome = null;
      _drawProblem = null;
    });
    final problem = await santa.draw();
    if (!mounted) return;
    setState(() {
      _drawProblem = problem;
      // Drawn already, as by the host's other phone, is drawn: the screen
      // moves on all the same.
      _outcome = problem == null || problem == SantaProblem.alreadyDrawn
          ? DrawOutcome.done
          : DrawOutcome.failed;
    });
  }

  void _settled(DrawOutcome outcome) {
    ref.read(santaDrawPlayingProvider(_eventId).notifier).end();
    if (outcome == DrawOutcome.done) return;
    final problem = _drawProblem ?? SantaProblem.unreachable;
    final impossible = problem == SantaProblem.impossible;
    setState(() {
      _drawing = false;
      if (impossible) {
        _impossiblePairs = widget.detail.pairs.toSet();
        _impossibleCount++;
      }
    });
    if (!impossible) {
      _toast(SantaHostChange.draw, problem, () => unawaited(_draw()));
    }
  }

  /// The problem toast for [change], whose Retry sends it again when that
  /// could help, or reads the Secret Santa again when it is out of date.
  void _toast(
    SantaHostChange change,
    SantaProblem problem,
    VoidCallback retry,
  ) {
    final strings = AppLocalizations.of(context);
    ToastHost.maybeOf(context)?.show(
      AppToastMessage.problem(
        santaHostProblemWords(strings, change, problem),
        onRetry: santaHostCanRetry(problem) ? retry : _readAgain,
      ),
    );
  }

  void _readAgain() {
    unawaited(
      _santa.refresh().then<void>(
        (_) {},
        onError: (Object _) {
          if (!mounted) return;
          final strings = AppLocalizations.of(context);
          ToastHost.maybeOf(context)?.show(
            AppToastMessage.problem(strings.refreshFailed, onRetry: _readAgain),
          );
        },
      ),
    );
  }
}
