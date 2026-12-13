import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/limits_providers.dart';
import '../../../core/config/santa_limits.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../crew/crew_providers.dart';
import '../../one_offs/one_off_crew.dart';
import '../../nudge/nudge_kind.dart';
import '../../nudge/nudge_providers.dart';
import '../data/santa_failure.dart';
import '../models/santa_detail.dart';
import '../models/santa_pair.dart';
import '../state/santa_controller.dart';
import '../state/santa_providers.dart';
import '../widgets/drawing_names.dart';
import 'add_pair_sheet.dart';
import 'draw_confirm_sheet.dart';
import 'draw_section.dart';
import 'gift_limit_section.dart';
import 'pairs_section.dart';
import 'santa_draw_stage.dart';
import 'santa_host_people.dart';
import 'santa_host_words.dart';
import 'santa_nudges_on.dart';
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
/// whatever would conflict with it can't be tapped. A gift limit saving
/// conflicts with nothing but itself, since it saves when the field is
/// left, as a tap elsewhere begins: Draw names then waits for it, and
/// draws nothing when it didn't save. Draw names waits, too, until the
/// limits say the fewest a draw takes.
///
/// Each person who hasn't answered has Nudge on their row while the event
/// is on (`santaNudgesOnProvider`), kind santa (Sprint 6).
///
/// Draw names asks first (MvpSantaDraw). Then the setup fades and Motion
/// 24 · Drawing names plays while the server draws, with
/// `santaDrawPlayingProvider` set so the screen waits for it. Drawn, the
/// ring closes and the screen moves on to the drawn state; if the Secret
/// Santa read again after the draw hasn't come yet, the closed ring waits
/// for it, and when that read fails a toast offers to read it again.
/// Otherwise the setup comes back: pairs that leave no way to draw say so
/// under the pairs, and any other problem is a toast.
///
/// While the ring plays the setup's height is held, so what is under it
/// doesn't jump up when the setup fades: the screen moves on, or the setup
/// comes back, into the same room.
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

  /// Whether the draw stopped because the gift limit before it didn't
  /// save, which says so itself, under the field or in its own toast.
  bool _limitStopped = false;

  /// The gift limit's save while it runs, which a draw waits for.
  Future<SantaProblem?>? _giftSave;

  /// The setup's height, last laid out, held while the ring plays.
  double _setupHeight = 0;

  /// The pairs when the server last said they leave no way to draw, and
  /// how many draws it has said so for. Cleared once a pair is removed or
  /// who's in changes, either of which may leave a way.
  Set<SantaPair>? _impossiblePairs;
  int _impossibleCount = 0;

  String get _eventId => widget.detail.eventId;

  SantaController get _santa =>
      ref.read(santaControllerProvider(_eventId).notifier);

  @override
  void didUpdateWidget(SantaHostSetup oldWidget) {
    super.didUpdateWidget(oldWidget);
    final joined = widget.detail.joinedIds.toSet();
    if (!setEquals(joined, oldWidget.detail.joinedIds.toSet())) {
      _impossiblePairs = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = widget.detail;
    final strings = AppLocalizations.of(context);
    final groupId = detail.groupId;
    // On a one-off, its people with accounts (Sprint 17).
    final crew = ref
        .watch(
          groupId == null
              ? oneOffAccountsCrewProvider(_eventId)
              : crewGroupProvider(groupId),
        )
        .value;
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
          ? ConstrainedBox(
              key: ValueKey(('drawing', _drawTurn)),
              constraints: BoxConstraints(minHeight: _setupHeight),
              child: Align(
                alignment: AlignmentDirectional.topCenter,
                child: DrawingNames(
                  people: _ring,
                  outcome: _outcome,
                  onSettled: _settled,
                ),
              ),
            )
          : MeasuredHeight(
              key: const ValueKey('setup'),
              onHeight: (height) => _setupHeight = height,
              child: _setup(detail, people, limits, work),
            ),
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
    // A gift limit saves as its field is left, on the pointer's way down
    // to whatever is tapped next: that tap still lands.
    final pairsFree = free || work == SantaWork.settingGiftLimit;
    final drawFree = pairsFree;
    final joined = detail.joinedIds;
    // Until the limits say the fewest a draw takes, it waits.
    final enough = minPeople != null && joined.length >= minPeople;
    final NudgeTopic? nudges = ref.watch(santaNudgesOnProvider(_eventId))
        ? (_eventId, NudgeKind.santa)
        : null;
    final was = _impossiblePairs;
    final stillImpossible =
        was != null && detail.pairs.toSet().containsAll(was);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        GiftLimitSection(
          savedDollars: detail.budgetDollars,
          maxDollars: limits?.budgetMaxDollars,
          enabled: giftFree,
          onSave: _saveGiftLimit,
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
            nudges: nudges,
            onStale: () {
              if (nudges != null) {
                ref.invalidate(nudgedRecentlyProvider(nudges));
              }
              _readAgain();
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space4),
          child: DrawSection(
            minPeople: minPeople,
            onDraw: drawFree && enough
                ? () => _askAndDraw(detail, people)
                : null,
          ),
        ),
      ],
    );
  }

  Future<SantaProblem?> _saveGiftLimit(int? dollars) {
    final save = _santa.setGiftLimit(dollars);
    _giftSave = save;
    unawaited(
      save.whenComplete(() {
        if (identical(_giftSave, save)) _giftSave = null;
      }),
    );
    return save;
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
      _limitStopped = false;
    });
    // A gift limit still saving goes first; one that didn't save stops
    // the draw, which would lock the limit the host meant to change.
    final limit = _giftSave;
    if (limit != null && await limit != null) {
      if (!mounted) return;
      setState(() {
        _limitStopped = true;
        _outcome = DrawOutcome.failed;
      });
      return;
    }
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
    if (outcome == DrawOutcome.done) {
      if (!widget.detail.isDrawn) _waitForDrawn();
      return;
    }
    if (_limitStopped) {
      setState(() => _drawing = false);
      return;
    }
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

  void _readAgain() => _toastIfFails(_santa.refresh());

  /// The ring has closed on names drawn, but the Secret Santa read again
  /// after the draw hasn't come yet: wait for that read, and when it
  /// fails, toast with Retry, which reads it again.
  void _waitForDrawn() =>
      _toastIfFails(ref.read(santaDetailProvider(_eventId).future));

  void _toastIfFails(Future<SantaDetail> read) {
    unawaited(
      read.then<void>(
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
