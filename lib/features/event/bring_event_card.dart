import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../bring/models/bring_list.dart';
import '../bring/models/slot.dart';
import '../bring/screen/bring_navigation.dart';
import '../bring/state/bring_controller.dart';
import '../bring/widgets/bring_faces.dart';
import '../bring/widgets/bring_row.dart';
import '../bring/widgets/bring_tile_look.dart';
import 'bring_card_actions.dart';
import 'event_tab.dart';
import '../one_offs/event_crew.dart';
import '../../core/setup/setup_gate.dart';

/// The Bring list card on the event page (MvpEvent): "Bring list" in
/// `headline`, "4 of 6 claimed" (or "Nothing yet") at its end in
/// `callout`, `text-muted`, and under it, `space-2` below, the list's
/// first [shown] things as rows on `bg`, `space-2` apart (Caleb, Dec 8:
/// rows rather than the boards' two tiles), then "8 more" in `footnote`,
/// `text-muted`, when there are more. Claim and Undo work on the card in place
/// (`BringCardActions`); a tap anywhere else opens the Bring list screen
/// inside the tab the page is in.
///
/// The count goes under the heading once the two wouldn't fit side by
/// side, at the largest text on a small phone (`TextAndEnd`). Until the
/// list has loaded, and if it can't, the card shows its heading alone and
/// still opens the screen, which has its own loading and error states.
class BringEventCard extends ConsumerWidget {
  const BringEventCard({super.key, required this.eventId});

  final String eventId;

  /// How many things the card shows before "8 more".
  static const shown = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final list = ref.watch(shownBringListProvider(eventId)).value;
    final crew = list == null
        ? null
        : switch (eventCrewOf(
            eventId: eventId,
            groupId: list.groupId,
            oneOffId: ref.watch(currentOneOffIdProvider),
          )) {
            final crewOf? => ref.watch(crewOf).value,
            null => null,
          };
    final heading = Semantics(
      // Its own node, so it's heard as a heading inside the card's button.
      container: true,
      header: true,
      child: Text(
        strings.eventBringTitle,
        style: AppTextStyles.headline.copyWith(color: c.text),
      ),
    );
    return AppCard(
      kind: AppCardKind.section,
      onTap: () => openBring(
        context,
        tabRoot: EventTab.of(context).root,
        eventId: eventId,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space2,
        children: [
          if (list == null)
            heading
          else
            TextAndEnd(
              endMaxShare: null,
              underGap: 0,
              text: heading,
              end: Text(
                list.isEmpty
                    ? strings.eventBringNothingYet
                    : strings.bringClaimedCount(list.claimed, list.total),
                style: AppTextStyles.callout.copyWith(color: c.textMuted),
              ),
            ),
          if (list != null && !list.isEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.space2,
              children: [
                for (final slot in list.slots.take(shown))
                  _row(
                    context,
                    ref,
                    list,
                    slot,
                    faces: crew == null ? null : BringFaces(crew),
                  ),
              ],
            ),
          if (list != null && list.total > shown)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space3,
              ),
              child: Text(
                strings.eventBringMore(list.total - shown),
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    WidgetRef ref,
    BringList list,
    Slot slot, {
    required BringFaces? faces,
  }) {
    final strings = AppLocalizations.of(context);
    final look = BringTileLook.of(list, slot);
    final claimer = slot.claimedBy;
    BringCardActions actions() => BringCardActions(
      eventId: eventId,
      // The app's own container, which outlives this card, so a Retry in
      // a toast still works after it goes.
      container: ProviderScope.containerOf(context, listen: false),
      toasts: ToastHost.maybeOf(context),
      strings: strings,
    );
    return BringRow(
      key: ValueKey(slot.id),
      label: slot.label,
      look: look,
      inCard: true,
      face: claimer == null ? null : faces?.faceOf(claimer),
      name: switch (look) {
        BringTileLook.yours => strings.bringYou,
        _ => claimer == null ? null : faces?.nameOf(claimer),
      },
      onClaim: look == BringTileLook.claimable
          ? () => actions().claim(slot.id)
          : null,
      onUndo: look == BringTileLook.yours
          ? () => actions().undo(slot.id)
          : null,
    );
  }
}
