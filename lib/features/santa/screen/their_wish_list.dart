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
/// two per row, each opening its link in the browser. A list they haven't
/// written says so.
///
/// As the card turns, each part rises in on its own, in order: the title
/// and note first, then each link tile, `durationStagger` apart, each up
/// `space-3` over `durationBase` (Motion 8, "Wish list items rise in",
/// Settle, 60 ms apart; `sRise` 12 px over 400 ms). With Reduce Motion on
/// they are simply there.
class TheirWishList extends ConsumerWidget {
  const TheirWishList({
    super.key,
    required this.name,
    required this.wish,
    required this.revealed,
  });

  /// Their first name, or null when it can't be read, as for someone who
  /// has left the group: the list is then just "Their wish list".
  final String? name;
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
    final shown = name;
    final title = shown == null
        ? strings.santaTheirWishList
        : strings.santaNamedWishList(shown);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _rise(
          0,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SantaOverline(title),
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
            ],
          ),
        ),
        if (wish.links.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space2),
            child: AppTileGrid(
              semanticLabel: title,
              tiles: [
                for (final (i, link) in wish.links.indexed)
                  _rise(
                    i + 1,
                    AppLinkTile(
                      link: link.uri,
                      name: link.name,
                      onTap: () =>
                          unawaited(openWishLink(context, ref, link.uri)),
                    ),
                    key: ValueKey(link.url),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  /// One part of the list rising in, [order] staggers after the first.
  static Widget _rise(int order, Widget child, {Key? key}) => RiseIn(
    key: key,
    order: order,
    after: AppDurations.durationFast,
    distance: AppSpacing.space3,
    length: AppDurations.durationBase,
    child: child,
  );
}
