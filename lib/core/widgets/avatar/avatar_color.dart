import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// A person's avatar ground: one of fifteen, picked from their account id
/// and the same in every group (Avatar README, Dec 7). It never means a
/// status.
///
/// It is the same in every theme too: [plum], [coral] and [lavender] read
/// `member-plum`, `member-coral` and `member-lavender`, the original
/// colours under names of their own, never the brand's `plum`, `coral`
/// and `lavender`, which a group's theme changes (themes-1, Part A).
enum AvatarColor {
  plum,
  sunny,
  mint,
  coral,
  lavender,
  sky,
  rose,
  lime,
  peach,
  berry,
  ocean,
  pine,
  cocoa,
  slate,
  butter;

  /// The first five, in the order faces with no account take them.
  static const _rotation = [plum, sunny, mint, coral, lavender];

  /// A colour for the face in place [joinOrder] (from 0) when there is no
  /// account to pick from, as on an invite's preview: plum, sunny, mint,
  /// coral, lavender, then round again.
  static AvatarColor forJoinOrder(int joinOrder) =>
      _rotation[joinOrder % _rotation.length];

  /// The colour that is [personId]'s in every group they are in (Caleb,
  /// Sprint 16): picked once from their account id, so it never changes
  /// with the group, unlike a place in a join order.
  static AvatarColor forPerson(String personId) {
    // FNV-1a over the id: the same answer on every phone and every run,
    // which `String.hashCode` doesn't promise.
    var hash = 0x811c9dc5;
    for (final unit in personId.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return values[hash % values.length];
  }

  Color ground(AppColors c) => switch (this) {
    AvatarColor.plum => c.memberPlum,
    AvatarColor.sunny => c.sunny,
    AvatarColor.mint => c.mint,
    AvatarColor.coral => c.memberCoral,
    AvatarColor.lavender => c.memberLavender,
    AvatarColor.sky => c.sky,
    AvatarColor.rose => c.rose,
    AvatarColor.lime => c.lime,
    AvatarColor.peach => c.peach,
    AvatarColor.berry => c.berry,
    AvatarColor.ocean => c.ocean,
    AvatarColor.pine => c.pine,
    AvatarColor.cocoa => c.cocoa,
    AvatarColor.slate => c.slate,
    AvatarColor.butter => c.butter,
  };

  /// The initial's colour on [ground].
  Color ink(AppColors c) => switch (this) {
    AvatarColor.plum => c.onPlum,
    AvatarColor.sunny => c.onSunny,
    AvatarColor.mint => c.onMint,
    AvatarColor.coral => c.onMemberCoral,
    AvatarColor.lavender => c.onMemberLavender,
    AvatarColor.sky => c.onSky,
    AvatarColor.rose => c.onRose,
    AvatarColor.lime => c.onLime,
    AvatarColor.peach => c.onPeach,
    AvatarColor.berry => c.onBerry,
    AvatarColor.ocean => c.onOcean,
    AvatarColor.pine => c.onPine,
    AvatarColor.cocoa => c.onCocoa,
    AvatarColor.slate => c.onSlate,
    AvatarColor.butter => c.onButter,
  };
}
