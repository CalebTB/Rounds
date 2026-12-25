import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/birthday_day_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../birthday_models.dart';
import '../birthday_providers.dart';
import '../day/birthday_day_providers.dart';

/// Home's card on your birthday, one per group (V2BdayHomeDay, Builds 16):
/// all day, above Coming up, a `plum` hero card in `radius-lg` with
/// `space-4` inside and `space-3` between its three parts: the coral cake
/// tile beside "TODAY · YOUR BIRTHDAY" and "A card from The Usuals"; the
/// signers' faces, ringed in `plum`, and "7 messages"; and Open your card,
/// which plays Motion 49 from the window (`BirthdayCardOpener`, Part D's).
///
/// Showing, it tells the envelope's watch that Home is showing a card
/// today, so a start that didn't come through the after-Home gate still
/// brings the envelope up once (Builds 13).
class HomeYourCardCard extends ConsumerStatefulWidget {
  const HomeYourCardCard({super.key, required this.birthday});

  final YourCard birthday;

  @override
  ConsumerState<HomeYourCardCard> createState() => _HomeYourCardCardState();
}

class _HomeYourCardCardState extends ConsumerState<HomeYourCardCard> {
  @override
  void initState() {
    super.initState();
    ref.read(birthdayEnvelopeWatchProvider).homeCardShown();
  }

  void _open() => unawaited(
    ref
        .read(birthdayCardOpenerProvider)
        .open(context, widget.birthday.card.planId, fromWindow: true),
  );

  @override
  Widget build(BuildContext context) {
    // Kept for as long as the card shows, so a return to the app finds it.
    ref.watch(birthdayEnvelopeWatchProvider);
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final card = widget.birthday.card;
    final count = card.notes.length;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.plum,
        borderRadius: BorderRadius.circular(AppRadii.radiusLg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.space3,
          children: [
            MergeSemantics(
              child: Row(
                spacing: AppSpacing.space3,
                children: [
                  const _CakeTile(),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          words.birthdayYourDayOverline.toUpperCase(),
                          style: AppTextStyles.overline.copyWith(
                            color: c.onPlumMuted,
                          ),
                        ),
                        Semantics(
                          header: true,
                          child: Text(
                            words.birthdayCardFromGroup(card.groupName),
                            style: AppTextStyles.title2.copyWith(
                              color: c.onPlum,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (count > 0)
              // Heard as one: "7 friends signed it, 7 messages".
              MergeSemantics(
                child: Row(
                  spacing: AppSpacing.space2,
                  children: [
                    AppAvatarStack(
                      people: [
                        for (final note in card.notes.take(
                          AppAvatarStack.shown,
                        ))
                          (
                            name: note.authorName,
                            color: note.color,
                            photo: null,
                            id: note.authorId,
                          ),
                      ],
                      semanticLabel: words.birthdaySignersLabel(count),
                      size: AvatarSize.xs,
                      ring: c.plum,
                    ),
                    Expanded(
                      child: Text(
                        words.birthdayMessageCount(count),
                        style: AppTextStyles.footnote.copyWith(
                          color: c.onPlumMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            AppButton(
              label: words.birthdayOpenYourCard,
              onPressed: _open,
              size: AppButtonSize.medium,
              tone: AppButtonTone.accent,
            ),
          ],
        ),
      ),
    );
  }
}

/// The `coral` tile with the cake, `date-tile-lg` square in `radius-md`.
class _CakeTile extends StatelessWidget {
  const _CakeTile();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: const Size.square(AppSizes.dateTileLg),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.coral,
            borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          ),
          child: Center(
            child: AppIcon(
              AppIcons.cake,
              size: BirthdayDayAmounts.homeCakeIcon,
              color: c.onCoral,
              ground: c.coral,
            ),
          ),
        ),
      ),
    );
  }
}
