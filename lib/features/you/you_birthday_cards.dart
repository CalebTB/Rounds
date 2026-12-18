import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/freshness.dart';
import '../../core/theme/birthday_day_amounts.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../birthday/birthday_models.dart';
import '../birthday/birthday_providers.dart';

/// Your profile's Birthday cards (V2BdayYouCards, Builds 19): every card
/// you have received, newest first, as rows in one list group headed
/// "BIRTHDAY CARDS", each "The Usuals" over "Dec 15, 2026 · 7 messages",
/// and "Only you see your cards." under them. A row opens its card with
/// Motion 49 from the window (`BirthdayCardOpener`, Part D's).
///
/// Only on your own profile, and nobody else's: the server gives each
/// person their own cards alone (`birthday_cards()`). Nothing takes its
/// place with no cards, while they load or when the read fails. Read
/// again when the app comes back to the front or the day turns, so a card
/// that came today shows.
class YouBirthdayCards extends ConsumerWidget {
  const YouBirthdayCards({super.key, this.padding = EdgeInsets.zero});

  /// Round the section, when it shows.
  final EdgeInsets padding;

  /// Each row's tile takes a ground in turn, newest first (V2BdayYouCards:
  /// `plum`, then `mint`).
  static List<({Color ground, Color ink})> grounds(AppColors c) => [
    (ground: c.plum, ink: c.onPlum),
    (ground: c.mint, ink: c.onMint),
    (ground: c.sunny, ink: c.onSunny),
    (ground: c.coral, ink: c.onCoral),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(
      freshnessProvider,
      (_, _) => ref.invalidate(myBirthdayCardsProvider),
    );
    final cards =
        ref.watch(myBirthdayCardsProvider).value ?? const <BirthdayCard>[];
    if (cards.isEmpty) return const SizedBox.shrink();
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final tiles = grounds(c);
    final section = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space2,
      children: [
        AppListGroup(
          label: words.youBirthdayCardsHeading,
          children: [
            for (final (i, card) in cards.indexed)
              AppListRow(
                title: card.groupName,
                subtitle: words.youBirthdayCardLine(
                  card.birthday.toDateTime(),
                  card.notes.length,
                ),
                leading: _CardsTile(tint: tiles[i % tiles.length]),
                onTap: () => unawaited(
                  ref
                      .read(birthdayCardOpenerProvider)
                      .open(context, card.planId, fromWindow: true),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
          child: Text(
            words.youBirthdayCardsOnlyYou,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ),
      ],
    );
    return Padding(padding: padding, child: section);
  }
}

/// A row's tile: the cards on [tint], `avatar-md` square in `radius-sm`.
class _CardsTile extends StatelessWidget {
  const _CardsTile({required this.tint});

  final ({Color ground, Color ink}) tint;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.fromSize(
      size: const Size.square(AppSizes.avatarMd),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tint.ground,
          borderRadius: BorderRadius.circular(AppRadii.radiusSm),
        ),
        child: Center(
          child: AppIcon(
            AppIcons.cards,
            size: BirthdayDayAmounts.cardsRowIcon,
            color: tint.ink,
            ground: tint.ground,
          ),
        ),
      ),
    ),
  );
}
