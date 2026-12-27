import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'answers_table.dart';

/// A person's name down the side of Everyone's answers (MvpPollGrid):
/// their face at `avatar-xs` in their colour, `space-2` before their name
/// in `callout`, "You" for your own, on one line ending in "…".
///
/// Every name is drawn at [scaler], one text size for the whole column
/// (`namesScaler`).
///
/// Without [face] it is the name alone, as in a grid that slides once the
/// names no longer fit beside a face (V2DaysTenGridLarge).
class AnswersName extends StatelessWidget {
  const AnswersName({
    super.key,
    required this.person,
    required this.scaler,
    this.face = true,
  });

  final AnswersPerson person;
  final TextScaler scaler;
  final bool face;

  /// The words on [person]'s row: "You" for your own, or their first name.
  static String wordsFor(AppLocalizations strings, AnswersPerson person) =>
      person.isYou ? strings.pollAnswersYou : person.member.firstName;

  /// How many times the size is tried again. Not a design value.
  static const _steps = 4;

  /// The text size the names are drawn at, with [room] for each: the
  /// phone's, or, when one of [names] wouldn't fit at it, the largest size
  /// between the default and the phone's at which each does.
  ///
  /// The name column is only two date tiles wide on a small phone with
  /// five days. A name too long for it ends in "…" (build notes, set 4);
  /// at the larger text sizes the names first give back the growth they
  /// can't fit, together, down to the default size, so "Sam" stays "Sam"
  /// rather than "S…". A name longer than its room even at the default
  /// size is cut there, and leaves the rest as they are.
  static TextScaler namesScaler(
    BuildContext context, {
    required Iterable<String> names,
    required double room,
  }) {
    final phone = MediaQuery.textScalerOf(context);
    // In the font the names are drawn in, so they are measured as drawn.
    final style = DefaultTextStyle.of(context).style.merge(
      AppTextStyles.callout,
    );
    final size = style.fontSize!;
    final grown = phone.scale(size) / size;
    if (grown <= 1) return phone;
    var fits = grown;
    for (final name in names) {
      final painter = TextPainter(
        text: TextSpan(text: name, style: style),
        textScaler: TextScaler.linear(fits),
        textDirection: Directionality.of(context),
        maxLines: 1,
      )..layout();
      // Too long even at the default size: cut, whatever the rest do.
      final atDefault = painter.width / fits;
      if (atDefault > room) {
        painter.dispose();
        continue;
      }
      // Text grows about in step with its size, so a few steps of the size
      // that would just fit settle where it does.
      for (var step = 0; step < _steps && painter.width > room; step++) {
        fits = math.max(1, fits * room / painter.width);
        painter
          ..textScaler = TextScaler.linear(fits)
          ..layout();
      }
      painter.dispose();
    }
    return fits == grown ? phone : TextScaler.linear(fits);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final member = person.member;
    return Row(
      spacing: AppSpacing.space2,
      children: [
        if (face)
          AppAvatar(
            name: member.firstName,
            color: AvatarColor.forPerson(member.id),
            personId: member.id,
            size: AvatarSize.xs,
          ),
        Flexible(
          child: Text(
            wordsFor(strings, person),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
            textScaler: scaler,
            style: AppTextStyles.callout.copyWith(color: context.colors.text),
          ),
        ),
      ],
    );
  }
}
