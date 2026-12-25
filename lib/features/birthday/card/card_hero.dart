import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../birthday_models.dart';
import 'birthday_card_words.dart';
import 'card_confetti.dart';

/// The top of the card, on plum (V2BdayCardOpen): the sixteen pieces of
/// confetti behind, the close button on the right of the top bar, then,
/// `space-2` in, the card's day in `overline`, the greeting in the
/// `display` style with the name on its own line in coral, and "The Usuals
/// signed a card for you." in `callout`, `on-plum-muted`.
///
/// Motion 49 moves it through [confetti], which falls in from
/// `avatar-lg` × 3 above as it fades in, and [greeting], which rises
/// `space-4` as it fades in. The greeting grows with the text size and
/// never breaks a word: a word wider than the card draws it all smaller
/// (`WidestWordFits`).
class CardHero extends StatelessWidget {
  const CardHero({
    super.key,
    required this.card,
    required this.personName,
    required this.onClose,
    this.confetti = 1,
    this.greeting = 1,
  });

  final BirthdayCard card;
  final String? personName;
  final VoidCallback onClose;
  final double confetti;
  final double greeting;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final muted = c.onPlumMuted;
    return Stack(
      children: [
        Positioned.fill(
          child: Opacity(
            opacity: confetti,
            child: Transform.translate(
              offset: Offset(0, -(1 - confetti) * BirthdayAmounts.confettiFall),
              child: const CardConfetti(
                pieces: BirthdayAmounts.cardConfetti,
                onPlum: true,
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(
            top: MediaQuery.paddingOf(context).top,
            left: AppSpacing.space4,
            right: AppSpacing.space4,
            bottom: AppSpacing.space5,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSizes.topBar),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: _CloseButton(
                    label: strings.birthdayCardClose,
                    onTap: onClose,
                  ),
                ),
              ),
              Opacity(
                opacity: greeting,
                child: Transform.translate(
                  offset: Offset(0, (1 - greeting) * BirthdayAmounts.noteRise),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.space2,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.space2,
                      children: [
                        Text(
                          birthdayCardDay(strings, card.birthday).toUpperCase(),
                          style: AppTextStyles.overline.copyWith(color: muted),
                        ),
                        Semantics(
                          container: true,
                          header: true,
                          child: WidestWordFits(
                            child: _Greeting(name: personName),
                          ),
                        ),
                        Text(
                          strings.birthdayCardSigned(card.groupName),
                          style: AppTextStyles.callout.copyWith(color: muted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Happy birthday," then [name] on its own line in `accent-on-primary`
/// (coral in the app's own look; themes-1), in `display`, `on-plum`.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final style = AppTextStyles.display.copyWith(color: c.onPlum);
    final name = this.name;
    final whole = birthdayGreeting(strings, name);
    final at = name == null ? -1 : whole.lastIndexOf(name);
    if (name == null || at < 0) return Text(whole, style: style);
    final before = whole.substring(0, at).trimRight();
    final after = whole.substring(at + name.length);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          if (before.isNotEmpty) TextSpan(text: '$before\n'),
          TextSpan(
            text: name,
            style: style.copyWith(color: c.accentOnPrimary),
          ),
          if (after.isNotEmpty) TextSpan(text: after),
        ],
      ),
      semanticsLabel: whole,
    );
  }
}

/// The card's X: an `icon-button` circle of `on-plum` with the close icon
/// in plum, in a `tap-min` target.
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.tapMin,
          minHeight: AppSizes.tapMin,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: SizedBox(
            width: AppSizes.iconButton,
            height: AppSizes.iconButton,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.onPlum,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: AppIcon(
                  AppIcons.close,
                  size: AppSizes.iconSm,
                  color: c.plum,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
