import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../models/bring_list.dart';
import '../models/slot.dart';
import '../widgets/bring_faces.dart';
import '../widgets/bring_landing_rows.dart';
import '../widgets/bring_row.dart';
import '../widgets/bring_tile_look.dart';
import 'bring_actions.dart';
import 'bring_add_tile.dart';
import 'bring_empty.dart';
import 'bring_header.dart';
import 'bring_remove_flow.dart';
import 'bring_words.dart';
import 'opened_glow.dart';

/// The bring list, loaded (MvpBring, MvpBringEmpty, MvpBringHost,
/// MvpBringMine): the title and its line, the things as rows one
/// after another, `space-2` apart, in the list's order (Caleb, Dec 8: rows
/// rather than the boards' tiles, so a long list stays compact), and the
/// note under them, all scrolling; the Add tile is pinned at the bottom of
/// the screen, right above the tabs (Caleb, Dec 8).
///
/// The list grows down from the top towards the Add tile, which stays put
/// (Caleb, Dec 8, as Motion 15 · Add to a list draws it): a thing added
/// lands in its place under the rest (`BringLandingRows`), and the list
/// follows it when you were at its end. An empty list shows the empty
/// state, which folds away as the first thing lands. A full list
/// ([maxPerEvent]) has no Add tile (Sprint 12, decision 7).
///
/// Opened from a grey line in the event's chat, the thing it names
/// ([openedFor]) comes into view and glows once (Motion 52, `OpenedGlow`).
class BringPage extends StatefulWidget {
  const BringPage({
    super.key,
    required this.list,
    required this.faces,
    required this.actions,
    this.labelMaxLength,
    this.maxPerEvent,
    this.openedFor,
  });

  final BringList list;
  final BringFaces faces;
  final BringActions actions;

  /// The limits, once known: until then the server has the last word.
  final int? labelMaxLength;
  final int? maxPerEvent;

  /// The id of the thing a grey line opened the list for.
  final String? openedFor;

  @override
  State<BringPage> createState() => _BringPageState();
}

class _BringPageState extends State<BringPage> {
  /// Inside the part that scrolls, where a toast rises above the Add tile.
  final _inside = GlobalKey();

  /// The row of the thing the list was opened for.
  final _opened = GlobalKey();

  /// [BringPage.actions], saying its problems from inside the part that
  /// scrolls, so a toast rises above the pinned Add tile, never over it.
  BringActions get _actions {
    final here = _inside.currentContext;
    return here == null
        ? widget.actions
        : BringActions.of(here, widget.actions.eventId);
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.list;
    final strings = AppLocalizations.of(context);
    final c = context.colors;
    final words = bringWords(strings, list);
    final max = widget.maxPerEvent;
    final full = max != null && list.total >= max;
    return PinnedActionBody(
      margin: AppSpacing.space4,
      actionGap: AppSpacing.space3,
      // The header has its own room under the top bar.
      contentTop: 0,
      content: Column(
        key: _inside,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BringHeader(title: strings.bringTitle, line: words.line),
          OpenedGlow(
            target: _opened,
            glows: widget.openedFor != null,
            radius: AppRadii.radiusMd,
            child: BringLandingRows(
              children: [
                for (final slot in list.slots)
                  // Always wrapped, so every row keeps its state.
                  KeyedSubtree(
                    key: ValueKey(slot.id),
                    child: _row(context, strings, slot),
                  ),
              ],
            ),
          ),
          Unfold(
            open: list.isEmpty,
            heightCurve: AppEasing.easeGlide,
            // Full width, so the empty state centres in the screen.
            child: SizedBox(
              width: double.infinity,
              child: BringEmpty(title: strings.bringEmptyTitle),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space4,
              AppSpacing.space2,
              AppSpacing.space4,
              0,
            ),
            child: TickIn(
              value: words.foot,
              child: Text(
                words.foot,
                textAlign: list.isEmpty ? TextAlign.center : TextAlign.start,
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ),
          ),
        ],
      ),
      // Pinned at the bottom, right above the tabs, or above the keyboard
      // while the field is open: the tab shell's own Scaffold lifts its
      // body clear of either. At the largest text on a small phone it
      // gives way and scrolls after the list (`PinnedActionBody`).
      action: full
          ? const SizedBox.shrink()
          : BringAddTile(
              key: const ValueKey(BringAddTile),
              maxLength: widget.labelMaxLength,
              add: (label) => _actions.add(label),
              onProblem: (problem, retry) =>
                  _actions.sayAddProblem(problem, retry),
            ),
    );
  }

  Widget _row(BuildContext context, AppLocalizations strings, Slot slot) {
    final list = widget.list;
    final faces = widget.faces;
    final look = BringTileLook.of(list, slot);
    final claimer = slot.claimedBy;
    final yours = look == BringTileLook.yours;
    return BringRow(
      key: slot.id == widget.openedFor ? _opened : null,
      label: slot.label,
      look: look,
      face: claimer == null ? null : faces.faceOf(claimer),
      name: claimer == null
          ? null
          : yours
          ? strings.bringYou
          : faces.nameOf(claimer),
      onClaim: look == BringTileLook.claimable
          ? () => unawaited(_actions.claim(slot.id))
          : null,
      onUndo: yours ? () => unawaited(_actions.undo(slot.id)) : null,
      onRemove: list.canRemove(slot)
          ? () => unawaited(
              removeFromBring(
                context,
                actions: _actions,
                list: list,
                slot: slot,
                faces: faces,
              ),
            )
          : null,
    );
  }
}
