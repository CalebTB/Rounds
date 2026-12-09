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

/// The bring list, loaded (MvpBring, MvpBringEmpty, MvpBringHost,
/// MvpBringMine): the title and its line, the things as rows one
/// after another, `space-2` apart, in the list's order (Caleb, Dec 8: rows
/// rather than the boards' tiles, so a long list stays compact), then the
/// Add tile under them, `space-3` below, and the note.
///
/// The list grows down from the top and the Add tile stays at the bottom
/// (Caleb, Dec 8, as Motion 15 · Add to a list draws it): a thing added
/// lands in its place and pushes the Add tile down (`BringLandingRows`).
/// An empty list shows the empty state above the Add tile, which folds
/// away as the first thing lands. A full list ([maxPerEvent]) has no Add
/// tile (Sprint 12, decision 7).
class BringPage extends StatelessWidget {
  const BringPage({
    super.key,
    required this.list,
    required this.faces,
    required this.actions,
    this.labelMaxLength,
    this.maxPerEvent,
  });

  final BringList list;
  final BringFaces faces;
  final BringActions actions;

  /// The limits, once known: until then the server has the last word.
  final int? labelMaxLength;
  final int? maxPerEvent;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final c = context.colors;
    final words = bringWords(strings, list);
    final max = maxPerEvent;
    final full = max != null && list.total >= max;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BringHeader(title: strings.bringTitle, line: words.line),
              BringLandingRows(
                children: [
                  for (final slot in list.slots) _row(context, strings, slot),
                ],
              ),
              Unfold(
                open: list.isEmpty,
                heightCurve: AppEasing.easeGlide,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.space6),
                  // Full width, so the empty state centres in the screen.
                  child: SizedBox(
                    width: double.infinity,
                    child: BringEmpty(title: strings.bringEmptyTitle),
                  ),
                ),
              ),
              if (!full)
                Padding(
                  // `space-3` under the last row: its own `space-2`, and
                  // `space-1` more.
                  padding: const EdgeInsets.only(top: AppSpacing.space1),
                  child: BringAddTile(
                    key: const ValueKey(BringAddTile),
                    maxLength: labelMaxLength,
                    add: actions.add,
                    onProblem: actions.sayAddProblem,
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
                    textAlign: list.isEmpty
                        ? TextAlign.center
                        : TextAlign.start,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, AppLocalizations strings, Slot slot) {
    final look = BringTileLook.of(list, slot);
    final claimer = slot.claimedBy;
    final yours = look == BringTileLook.yours;
    return BringRow(
      key: ValueKey(slot.id),
      label: slot.label,
      look: look,
      face: claimer == null ? null : faces.faceOf(claimer),
      name: claimer == null
          ? null
          : yours
          ? strings.bringYou
          : faces.nameOf(claimer),
      onClaim: look == BringTileLook.claimable
          ? () => unawaited(actions.claim(slot.id))
          : null,
      onUndo: yours ? () => unawaited(actions.undo(slot.id)) : null,
      onRemove: list.canRemove(slot)
          ? () => unawaited(
              removeFromBring(
                context,
                actions: actions,
                list: list,
                slot: slot,
                faces: faces,
              ),
            )
          : null,
    );
  }
}
