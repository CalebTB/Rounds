import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// How one note on a birthday card looks: its tint and how far it turns
/// (V2BdayCard, V2BdayCardOpen). The seven looks, in the order
/// V2BdayCardOpen draws them, none turned past `tilt-lg`.
enum BirthdayNoteLook {
  coralBack(_Tint.coral, -AppAngles.tiltLg),
  mintForward(_Tint.mint, AppAngles.tiltSm),
  coralForward(_Tint.coral, AppAngles.tiltLg),
  mintMore(_Tint.mint, AppAngles.tiltMd),
  sunnyForward(_Tint.sunny, AppAngles.tiltMd),
  plainBack(_Tint.plain, -AppAngles.tiltMd),
  sunnyBack(_Tint.sunny, -AppAngles.tiltSm);

  const BirthdayNoteLook(this._tint, this.tilt);

  final _Tint _tint;

  /// The turn, in radians, clockwise when positive.
  final double tilt;

  /// The look of [authorId]'s note, the same on every board and every
  /// phone: a friend's note looks alike while signing and on the card.
  static BirthdayNoteLook forAuthor(String authorId) {
    // FNV-1a over the id, as `AvatarColor.forPerson` picks a colour.
    var hash = 0x811c9dc5;
    for (final unit in authorId.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return values[hash % values.length];
  }

  /// The note's ground: a tint, or `fill` for the plain one.
  Color ground(AppColors c) => switch (_tint) {
    _Tint.coral => c.coralTint,
    _Tint.mint => c.mintTint,
    _Tint.sunny => c.sunnyTint,
    _Tint.plain => c.fill,
  };

  /// The words and the name on [ground].
  Color ink(AppColors c) => switch (_tint) {
    _Tint.coral => c.coralInk,
    _Tint.mint => c.mintInk,
    _Tint.sunny => c.sunnyInk,
    _Tint.plain => c.text,
  };
}

enum _Tint { coral, mint, sunny, plain }
