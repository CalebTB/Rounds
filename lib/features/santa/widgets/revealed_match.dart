import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'popping_face.dart';

/// Your match, on the revealed face of the match card (MvpSantaRevealed):
/// YOU GOT, their `avatar-lg` face, their name in `title-1` and "Shh.
/// Keep it secret.", `space-1` apart and the face `space-1` further down.
///
/// [landing] runs as the face turns toward you (Motion 8, "Avatar pops,
/// name rises"): the face's circle pops in on `easePop`, then the name and
/// the line under it rise `space-3` into place and fade in on
/// `easeSettle`, a `durationStagger` apart, each over `durationBase`.
/// Words rise whole at their own size. Give it the card's landing, which
/// is all the way along when it isn't moving.
class RevealedMatch extends StatelessWidget {
  const RevealedMatch({super.key, required this.person, required this.landing});

  final AvatarPerson person;
  final Animation<double> landing;

  /// How long [landing] runs: the face, and the two lines after it.
  static final Duration length =
      AppDurations.durationBase + AppDurations.durationStagger * 2;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return AnimatedBuilder(
      animation: landing,
      builder: (context, _) {
        final pop = _part(0, AppEasing.easePop);
        return Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space1,
          children: [
            Text(
              strings.santaMatchYouGot.toUpperCase(),
              style: AppTextStyles.overline.copyWith(color: c.onPlumMuted),
            ),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space1),
              child: PoppingFace(
                person: person,
                size: AvatarSize.lg,
                scale: pop,
                shown: pop,
                ring: _ringFor(person, c),
              ),
            ),
            _Rising(
              rise: _part(1, AppEasing.easeSettle),
              child: OneWordFits(
                person.name,
                style: AppTextStyles.title1.copyWith(color: c.onPlum),
              ),
            ),
            _Rising(
              rise: _part(2, AppEasing.easeSettle),
              child: Text(
                strings.santaMatchKeepSecret,
                style: AppTextStyles.footnote.copyWith(color: c.onPlumMuted),
              ),
            ),
          ],
        );
      },
    );
  }

  /// The ring that keeps [person]'s face from vanishing into the plum
  /// card: `on-plum`, as a face takes on the picked person tile
  /// (`AppPersonTile`), for a `plum` face without a photo. Their colour
  /// stays theirs (Avatar README, "keeps it"), and every other face is
  /// drawn as the board draws it, without one.
  static Color? _ringFor(AvatarPerson person, AppColors c) =>
      person.photo == null && person.color == AvatarColor.plum
      ? c.onPlum
      : null;

  /// How far the [order]th part of the landing is along, on [curve].
  double _part(int order, Curve curve) {
    final at = landing.value * length.inMicroseconds;
    final from = (AppDurations.durationStagger * order).inMicroseconds;
    final t = (at - from) / AppDurations.durationBase.inMicroseconds;
    return curve.transform(t.clamp(0.0, 1.0));
  }
}

/// Words rising `space-3` into place as they fade in, [rise] from 0 to 1.
class _Rising extends StatelessWidget {
  const _Rising({required this.rise, required this.child});

  final double rise;
  final Widget child;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: rise.clamp(0.0, 1.0),
    child: Transform.translate(
      offset: Offset(0, AppSpacing.space3 * (1 - rise)),
      child: child,
    ),
  );
}
