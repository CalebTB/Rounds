import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../models/wish_list.dart';
import 'santa_overline.dart';
import 'wish_link_opening.dart';

/// Your match's wish list, under your match card (MvpSantaMatch,
/// MvpSantaRevealed).
///
/// While the card is hidden: THEIR WISH LIST over a card saying to reveal
/// your match first, so nothing of them shows. Once [revealed]: "SAM'S
/// WISH LIST" over their note in `body`, in a card, and their link tiles
/// two per row, each opening its link in the browser. It rises in as the
/// card turns (`RiseIn`); with Reduce Motion on it is simply there. A list
/// they haven't written says so.
class TheirWishList extends ConsumerWidget {
  const TheirWishList({
    super.key,
    required this.name,
    required this.wish,
    required this.revealed,
  });

  /// Their first name, or the strings' stand-in for someone who left.
  final String name;
  final WishList wish;
  final bool revealed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    if (!revealed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SantaOverline(strings.santaTheirWishList),
          AppCard(
            kind: AppCardKind.section,
            child: Text(
              strings.santaRevealToSee,
              style: AppTextStyles.callout.copyWith(color: c.textMuted),
            ),
          ),
        ],
      );
    }
    final note = wish.note;
    return RiseIn(
      after: AppDurations.durationFast,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SantaOverline(strings.santaNamedWishList(name)),
          if (wish.isEmpty)
            AppCard(
              kind: AppCardKind.section,
              child: Text(
                strings.santaNoWishYet,
                style: AppTextStyles.callout.copyWith(color: c.textMuted),
              ),
            ),
          if (note != null && note.isNotEmpty)
            AppCard(
              kind: AppCardKind.section,
              child: Text(
                note,
                style: AppTextStyles.body.copyWith(color: c.text),
              ),
            ),
          if (wish.links.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space2),
              child: AppTileGrid(
                semanticLabel: strings.santaNamedWishList(name),
                tiles: [
                  for (final link in wish.links)
                    AppLinkTile(
                      key: ValueKey(link.url),
                      link: link.uri,
                      name: link.name,
                      onTap: () =>
                          unawaited(openWishLink(context, ref, link.uri)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
