import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../birthday_models.dart';
import 'birthday_card_words.dart';
import 'envelope_drawing.dart';

/// Where the envelope stands in Motion 49, each step 0 to 1: the wobble's
/// turn, as a share of `tilt-lg` each way, and after the tap the ring
/// round Open it, the seal, the flaps and the letter.
typedef EnvelopeSteps = ({
  double wobble,
  double ring,
  double sealGone,
  double flap,
  double backFlap,
  double peek,
});

/// The envelope over the blurred Home (V2BdayEnvelope): the Window
/// component alone, with no peeks and no dots. On the blur the coral
/// overline with the cake, the card's day ("TUESDAY, DEC 15"), and
/// "Happy birthday, Priya" in `title-1`, with no close button; inside, the
/// envelope's picture, "A card from The Usuals" in `title-2` and
/// "Seven friends signed it for you." in `body`, `text-muted`; under it
/// Open it in plum and a plain Later.
///
/// With [place], one of two cards or more today, "1 OF 2" takes the
/// date's place, and the date moves under the greeting (Decided 11).
///
/// Open it calls [onOpen]; Later, a tap on the blur, a swipe down and
/// Android's back gesture all drop it ([onLater] for the ones drawn here;
/// the route takes the blur and the back gesture). Once [opening], its
/// buttons take no more taps.
class EnvelopeWindow extends StatelessWidget {
  const EnvelopeWindow({
    super.key,
    required this.card,
    required this.personName,
    required this.place,
    required this.steps,
    required this.opening,
    required this.onOpen,
    required this.onLater,
  });

  final BirthdayCard card;

  /// The birthday person's first name, or null when it couldn't be read.
  final String? personName;
  final ({int at, int of})? place;
  final EnvelopeSteps steps;
  final bool opening;
  final VoidCallback onOpen;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final from = strings.birthdayCardFrom(card.groupName);
    return IgnorePointer(
      ignoring: opening,
      child: WindowFrame(
        onClose: onLater,
        heading: _EnvelopeHeading(
          card: card,
          personName: personName,
          place: place,
        ),
        body: (context, fit) => WindowDeck(
          count: 1,
          index: 0,
          onIndex: (_) {},
          inset: fit.inset,
          peeks: fit.peeks,
          fills: fit.fills,
          windowLabel: (_) => from,
          content: (context, _) =>
              _EnvelopeView(card: card, personName: personName, steps: steps),
        ),
        footer: (context, fit) => _EnvelopeButtons(
          ring: steps.ring,
          onOpen: onOpen,
          onLater: onLater,
        ),
      ),
    );
  }
}

/// On the blur: the overline with the cake in `coral-ink`, upper case, and
/// the greeting in `title-1`, a header for screen readers; under it the
/// date when [place] took its line.
class _EnvelopeHeading extends StatelessWidget {
  const _EnvelopeHeading({
    required this.card,
    required this.personName,
    required this.place,
  });

  final BirthdayCard card;
  final String? personName;
  final ({int at, int of})? place;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final day = birthdayCardDay(strings, card.birthday);
    final place = this.place;
    final over = place == null
        ? day
        : strings.birthdayCardPlace(place.at, place.of);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space1,
      children: [
        MergeSemantics(
          child: Row(
            spacing: AppSpacing.space1,
            children: [
              AppIcon(
                AppIcons.cake,
                size: WhatsNewAmounts.overlineIcon,
                color: c.coralInk,
              ),
              Flexible(
                child: Text(
                  over.toUpperCase(),
                  style: AppTextStyles.overline.copyWith(color: c.coralInk),
                ),
              ),
            ],
          ),
        ),
        Semantics(
          container: true,
          header: true,
          // At the largest text sizes no word of it breaks.
          child: WidestWordFits(
            child: Text(
              birthdayGreeting(strings, personName),
              style: AppTextStyles.title1.copyWith(color: c.text),
            ),
          ),
        ),
        if (place != null)
          Text(day, style: AppTextStyles.body.copyWith(color: c.textMuted)),
      ],
    );
  }
}

/// Inside the window: the envelope's picture, then "A card from The
/// Usuals" in `title-2` and who signed in `body`, `text-muted`, `space-1`
/// apart, `space-4` under the picture.
class _EnvelopeView extends StatelessWidget {
  const _EnvelopeView({
    required this.card,
    required this.personName,
    required this.steps,
  });

  final BirthdayCard card;
  final String? personName;
  final EnvelopeSteps steps;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final name = personName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space4,
      children: [
        EnvelopeDrawing(
          groupName: card.groupName,
          personName: name,
          label: name == null
              ? strings.birthdayEnvelopePictureNoName(card.groupName)
              : strings.birthdayEnvelopePicture(card.groupName, name),
          wobble: steps.wobble,
          sealGone: steps.sealGone,
          flap: steps.flap,
          backFlap: steps.backFlap,
          peek: steps.peek,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.space1,
          children: [
            Text(
              strings.birthdayCardFrom(card.groupName),
              style: AppTextStyles.title2.copyWith(color: c.text),
            ),
            Text(
              birthdaySigners(strings, card.notes.length),
              style: AppTextStyles.body.copyWith(color: c.textMuted),
            ),
          ],
        ),
      ],
    );
  }
}

/// Under the window: Open it, a `button-lg` in plum, with the plum ring
/// that spreads from it as it is tapped ([ring], Motion 49), and Later
/// under it, `space-2` away: `headline` in `text-muted` on no ground, at
/// least `tap-min` tall across the full width.
class _EnvelopeButtons extends StatelessWidget {
  const _EnvelopeButtons({
    required this.ring,
    required this.onOpen,
    required this.onLater,
  });

  final double ring;
  final VoidCallback onOpen;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space2,
      children: [
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            AppButton(label: strings.birthdayEnvelopeOpen, onPressed: onOpen),
            if (ring > 0 && ring < 1)
              IgnorePointer(
                child: Opacity(
                  opacity: BirthdayAmounts.tapRingOpacity * (1 - ring),
                  child: Transform.scale(
                    scale:
                        BirthdayAmounts.tapRingFrom +
                        (1 - BirthdayAmounts.tapRingFrom) * ring,
                    child: SizedBox(
                      width: BirthdayAmounts.tapRingSize,
                      height: BirthdayAmounts.tapRingSize,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.plum,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        Pressable(
          onTap: onLater,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
            child: Center(
              child: Text(
                strings.birthdayEnvelopeLater,
                textAlign: TextAlign.center,
                style: AppTextStyles.headline.copyWith(color: c.textMuted),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
