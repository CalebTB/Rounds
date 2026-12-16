import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'nudged_tick.dart';
import 'waiting_person.dart';

/// One person on a Who hasn't list, as a tile two per row (V2NudgeWho): a
/// `surface` tile with the `outline` edge, at least `row-min` tall,
/// `space-2` by `space-3` inside, their `avatar-sm` face, their name in
/// `body-strong` and [line] under it in `footnote` and `text-muted`
/// ("Asked 5 days ago", "$16.00", "Nothing claimed"), each on one line
/// ending in "…".
///
/// Once [ticked], the tick pops on its corner after [tickAfter] (Motion
/// 32, `NudgedTick`). The tile is read as one: their name, then [line].
class WaitingTile extends StatelessWidget {
  const WaitingTile({
    super.key,
    required this.person,
    required this.line,
    this.ticked = false,
    this.tickAfter = Duration.zero,
  });

  final WaitingPerson person;
  final String line;
  final bool ticked;
  final Duration tickAfter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final tile = DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        border: Border.all(color: c.outline),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space3,
            vertical: AppSpacing.space2,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              AppAvatar(
                name: person.name,
                color: AvatarColor.forPerson(person.id),
                personId: person.id,
              ),
              Expanded(
                child: TileNameRoom(
                  room:
                      MediaQuery.textScalerOf(
                        context,
                      ).scale(AppTextStyles.bodyStrong.fontSize!) *
                      ComponentAmounts.personTileNameRoom,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OneLineText(
                        person.name,
                        style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                      ),
                      OneLineText(
                        line,
                        style: AppTextStyles.footnote.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Semantics(
      container: true,
      label: strings.waitingTileLabel(person.name, line),
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          tile,
          PositionedDirectional(
            top: -NudgeAmounts.tickOut,
            end: -NudgeAmounts.tickOut,
            child: NudgedTick(shown: ticked, after: tickAfter),
          ),
        ],
      ),
    );
  }
}
