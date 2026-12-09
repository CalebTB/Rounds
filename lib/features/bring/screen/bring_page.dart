import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../models/bring_list.dart';
import '../models/slot.dart';
import '../widgets/bring_faces.dart';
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
/// An empty list has the Add field open from the start in place of the
/// Add tile, and the empty state under it. A full list ([maxPerEvent])
/// has no Add tile (Sprint 12, decision 7).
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.space3,
                children: [
                  if (!list.isEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.space2,
                      children: [
                        for (final slot in list.slots)
                          _row(context, strings, slot),
                      ],
                    ),
                  if (!full)
                    BringAddTile(
                      key: const ValueKey(BringAddTile),
                      alwaysOpen: list.isEmpty,
                      maxLength: labelMaxLength,
                      add: actions.add,
                      onProblem: actions.sayAddProblem,
                    ),
                ],
              ),
              if (list.isEmpty) BringEmpty(title: strings.bringEmptyTitle),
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
