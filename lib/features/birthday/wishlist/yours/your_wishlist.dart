import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/group_limits_providers.dart';
import '../../../../core/config/limits_providers.dart';
import '../../../../core/setup/setup_gate.dart';
import '../../../../core/state/while_shown.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/button/fold_line.dart';
import '../../../../core/widgets/motion/moves_along.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../data/wishlist_repository.dart';
import '../state/my_wishlist_controller.dart';
import '../state/wishlist_providers.dart';
import 'wish_link_sheet.dart';

/// Your wishlist on your profile (V2BdayWishMine, Builds 1): "YOUR
/// WISHLIST" in `overline`, the links as tiles two per row with "Add a
/// link" at the end of the same grid, and "Friends can claim one before
/// your birthday. You never see who claimed what." under them in
/// `footnote` and `text-muted`, `space-2` apart, `space-1` in from the
/// sides, as Secret Santa's wish list is (Decided 2).
///
/// One list for every group (Builds 2). It takes as many links as the best
/// of your groups gives you: 10, or 30 with Rounds+ (limits-1, Builds 4;
/// `group_limits` says so for any of your groups, and `app_config`'s
/// `wish_links_max_count` for someone in none). Add a link goes once the
/// list is full, and nothing says why. A tile's cross removes it at once,
/// and it comes back with a problem toast if that didn't save; a tap on
/// the tile opens the sheet that changes it; a new or changed link shows
/// once it saved. The list looks the same whatever friends have claimed:
/// it is never told (Builds 5).
///
/// A list longer than a free one can be (`app_config`'s 10) shows as many
/// tiles as a free list has, its first 9 links and Add a link, or its
/// first 10 once Add a link is gone, and "Show all 22 links", which opens
/// the rest in place, with Add a link at their end, and "Show fewer",
/// which folds them away (V2WishMany, V2WishManyOpen; Builds 5). The
/// eleventh link folds the list; a link added while it is folded keeps it
/// folded, and Show all counts it. When Rounds+ ends every link is kept
/// and Add a link is simply gone until the list is under 10 again
/// (V2WishLapsed, Decided 13).
///
/// A new link fades into Add a link's place and Add a link moves along.
/// Show all: the list grows down on `easeSettle` in `durationBase`, each
/// link it opens fades in over `durationFast`, and Add a link moves along
/// to their end; Show fewer brings it back the same way (Motion 75 · A
/// longer wishlist). With Reduce Motion on nothing grows or slides: the
/// links are there at once and fade in.
///
/// Nothing shows while it is first read; a read that fails says so, with
/// Try again.
class YourWishlist extends ConsumerStatefulWidget {
  const YourWishlist({super.key, this.padding = EdgeInsets.zero});

  /// Round the section, when it shows.
  final EdgeInsets padding;

  @override
  ConsumerState<YourWishlist> createState() => _YourWishlistState();
}

class _YourWishlistState extends ConsumerState<YourWishlist> {
  /// Whether all of a long list's links show.
  bool _open = false;

  /// The links shown at the last build: one not among them is new, or
  /// was just opened, and fades in. Null until the list is first read,
  /// when nothing is new.
  Set<String>? _shown;

  Future<void> _save(Future<WishlistProblem?> Function() send) async {
    final strings = AppLocalizations.of(context);
    final toasts = ToastHost.maybeOf(context);
    final problem = await send();
    if (problem == null) return;
    toasts?.show(
      problem == WishlistProblem.refused
          ? AppToastMessage.confirm(strings.wishlistRefused)
          : AppToastMessage.problem(
              strings.wishlistSaveFailed,
              onRetry: () {
                if (mounted) unawaited(_save(send));
              },
            ),
    );
  }

  bool _hasLink(String url) =>
      (ref.read(shownMyWishlistProvider).value ?? const <Wish>[]).any(
        (wish) => wish.url == url,
      );

  MyWishlistController get _controller =>
      ref.read(myWishlistControllerProvider.notifier);

  Future<void> _addLink() async {
    final link = await showWishLinkSheet(context, hasLink: _hasLink);
    if (link == null || !mounted) return;
    await _save(() => _controller.add(url: link.url, name: link.name));
  }

  Future<void> _changeLink(Wish wish) async {
    final link = await showWishLinkSheet(
      context,
      hasLink: _hasLink,
      wish: wish,
    );
    if (link == null || !mounted) return;
    if (link.url == wish.url && link.name == wish.name) return;
    await _save(
      () => _controller.change(wish.id, url: link.url, name: link.name),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final wishes = ref.watch(shownMyWishlistProvider);
    final list = wishes.value;
    if (list == null && !wishes.hasError) return const SizedBox.shrink();
    // A free list's most links: a longer one folds past them.
    final free = ref.watch(santaLimitsProvider).value?.links;
    final groupId = ref.watch(currentGroupIdProvider);
    final max =
        (groupId == null ? null : ref.watch(groupLimitsProvider(groupId)).value)
            ?.wishLinksMaxCount ??
        free;

    final Widget body;
    if (list == null) {
      body = Row(
        spacing: AppSpacing.space3,
        children: [
          Expanded(
            child: Text(
              strings.wishlistLoadFailedLine,
              style: AppTextStyles.footnote.copyWith(color: c.textMuted),
            ),
          ),
          AppButton(
            label: strings.errorStateTryAgain,
            size: AppButtonSize.small,
            tone: AppButtonTone.secondary,
            onPressed: () => ref.invalidate(myWishlistProvider),
          ),
        ],
      );
    } else {
      final add = max == null || list.length < max
          ? MovesAlong(
              // The same tile wherever it is in the grid.
              key: const ValueKey(AppAddTile),
              child: AppAddTile(
                label: strings.wishlistAddTile,
                onTap: () => unawaited(_addLink()),
              ),
            )
          : null;
      final folds = free != null && list.length > free;
      final open = folds && _open;
      // Folded, as many tiles as a free list has, Add a link among them.
      final shown = folds && !open
          ? list.sublist(0, add == null ? free : free - 1)
          : list;
      final before = _shown;
      _shown = {for (final wish in shown) wish.id};
      final grows = ReduceMotion.plan(
        context,
        duration: AppDurations.durationBase,
        curve: AppEasing.easeSettle,
      );
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSize(
            // With Reduce Motion on it has its new size at once.
            duration: grows.duration,
            curve: grows.moves ? grows.curve : const Threshold(0),
            alignment: AlignmentDirectional.topStart,
            child: AppTileGrid(
              semanticLabel: strings.wishlistYoursHeading,
              tiles: [
                for (final wish in shown)
                  _FadesIn(
                    key: ValueKey(wish.id),
                    fresh: before != null && !before.contains(wish.id),
                    child: AppLinkTile(
                      link: wish.uri,
                      name: wish.name,
                      onTap: () => unawaited(_changeLink(wish)),
                      onRemove: () =>
                          unawaited(_save(() => _controller.remove(wish.id))),
                    ),
                  ),
                ?add,
              ],
            ),
          ),
          if (folds)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space2),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(AppRadii.radiusMd),
                  border: Border.all(color: c.outline),
                ),
                child: FoldLine(
                  label: open
                      ? strings.limitsShowFewer
                      : strings.limitsWishShowAll(list.length),
                  open: open,
                  onTap: () => setState(() => _open = !_open),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.space1,
              right: AppSpacing.space1,
              top: AppSpacing.space2,
            ),
            child: Text(
              strings.wishlistYoursFootnote,
              style: AppTextStyles.footnote.copyWith(color: c.textMuted),
            ),
          ),
        ],
      );
    }
    final section = Padding(
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
            child: Semantics(
              header: true,
              child: OneWordFits(
                strings.wishlistYoursHeading.toUpperCase(),
                style: AppTextStyles.overline.copyWith(color: c.textMuted),
              ),
            ),
          ),
          body,
        ],
      ),
    );
    if (groupId == null) return section;
    return WhileShown(listen: liveGroupLimitsProvider(groupId), child: section);
  }
}

/// A link's tile, fading in over `durationFast` when it is new ([fresh]
/// as it is first built); otherwise simply there.
class _FadesIn extends StatelessWidget {
  const _FadesIn({super.key, required this.fresh, required this.child});

  final bool fresh;
  final Widget child;

  @override
  Widget build(BuildContext context) => KeptTween<double>(
    tween: Tween(begin: fresh ? 0 : 1, end: 1),
    duration: AppDurations.durationFast,
    curve: AppEasing.easeSettle,
    child: child,
    builder: (context, shown, tile) =>
        Opacity(opacity: shown.clamp(0, 1), child: tile),
  );
}
