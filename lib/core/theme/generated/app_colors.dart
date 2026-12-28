// GENERATED from design/tokens.json by tool/generate_theme.dart.
// Do not edit. Change the token, then run: dart run tool/generate_theme.dart

import 'package:material_ui/material_ui.dart';

/// The colour tokens. Read them with `context.colors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.plum,
    required this.coral,
    required this.sunny,
    required this.mint,
    required this.lavender,
    required this.bg,
    required this.surface,
    required this.fill,
    required this.border,
    required this.outline,
    required this.raised,
    required this.text,
    required this.textMuted,
    required this.textSubtle,
    required this.onPlum,
    required this.onPlumMuted,
    required this.accentOnPrimary,
    required this.onCoral,
    required this.onSunny,
    required this.onMint,
    required this.mintTint,
    required this.mintInk,
    required this.coralTint,
    required this.coralInk,
    required this.sunnyTint,
    required this.sunnyInk,
    required this.danger,
    required this.onDanger,
    required this.sky,
    required this.onSky,
    required this.rose,
    required this.onRose,
    required this.lime,
    required this.onLime,
    required this.peach,
    required this.onPeach,
    required this.berry,
    required this.onBerry,
    required this.ocean,
    required this.onOcean,
    required this.pine,
    required this.onPine,
    required this.cocoa,
    required this.onCocoa,
    required this.slate,
    required this.onSlate,
    required this.butter,
    required this.onButter,
    required this.memberPlum,
    required this.memberCoral,
    required this.onMemberCoral,
    required this.memberLavender,
    required this.onMemberLavender,
    required this.scrim,
  });

  /// Brand ink and the primary ground: primary buttons, picked controls,
  /// toasts, your own chat bubbles, the app icon. Deep plum in light; a
  /// brighter violet in dark so it still stands out from the dark ground (3.1:1
  /// on surface). Text on it is on-plum. The launch and Welcome screens always
  /// use the light value.
  final Color plum;

  /// Brand accent, the same in both themes. The one accent action on a screen
  /// (Get started, Pay), the Up next date tile, unread dots. Text on it is
  /// on-coral, never white (white is 2.8:1). As a dot or icon on a light
  /// surface it is under 3:1, so always pair it with bold text there.
  final Color coral;

  /// Warm signal, the same in both themes: birthdays and gift actions, and a
  /// member colour. Text on it is on-sunny.
  final Color sunny;

  /// Positive signal, the same in both themes: going, paid, done, and a member
  /// colour. Text and icons on it are on-mint, never white (2.6:1).
  final Color mint;

  /// Soft brand tint: illustration shapes, the group tile, the outline of an
  /// open tile. Pale in light, a muted violet in dark. Text on it is `text`
  /// (9.3:1 light, 6.7:1 dark). Never text itself.
  final Color lavender;

  /// Screen background. Also the inset ground inside a card: a neutral date
  /// tile, the track of a choice control that sits in a card. The darkest layer
  /// in dark.
  final Color bg;

  /// Cards, list groups, sheets, text fields, the top bar and the tab bar. One
  /// step lighter than bg in dark; never assume it is white.
  final Color surface;

  /// Quiet control ground: secondary and icon buttons, segmented track, switch
  /// off-track, neutral chips, the resting ring of a text field, skeleton
  /// blocks, the tab bar hairline. In dark it is lighter than surface, so
  /// controls lift off a card.
  final Color fill;

  /// Hairline between rows inside a list group. Soft in light (1.2:1 on
  /// surface); lighter than the card in dark (1.6:1 on surface) so each row
  /// reads on its own. Decorative only; never the only cue that something is a
  /// control.
  final Color border;

  /// Edge of a neutral shape that has a job: a card, a list group, a plain
  /// tile, an action tile in a sheet, a control's track, a friend's chat
  /// bubble. Clear in light, where the grounds separate things by themselves.
  /// In dark it is the border colour, because surface and bg sit close in tone
  /// (1.6:1 on surface, 1.8:1 on bg). Never on a coloured fill, and never on
  /// the small inset behind an icon or a date.
  final Color outline;

  /// The lifted part of a control: the thumb of a segmented control, a round
  /// stepper button, the remove badge on a tile. White in light. In dark it is
  /// lighter than fill (1.4:1), so it reads as raised instead of sunk. Text on
  /// it is text (8.7:1 dark) or text-muted (5.0:1 dark).
  final Color raised;

  /// Primary text and icons on bg, surface and fill (12.7:1 or better in light,
  /// 12.1:1 or better in dark).
  final Color text;

  /// Secondary text: meta lines, section labels, helper text. Light: 7.9:1 on
  /// surface, 7.0:1 on bg, 6.2:1 on fill. Dark: 8.7:1, 9.7:1, 6.9:1.
  final Color textMuted;

  /// Tertiary text and quiet icons: placeholders, resting field labels,
  /// inactive tabs, chevrons, disabled labels. Light: 5.9:1 on surface, 5.3:1
  /// on bg, 4.6:1 on fill. Dark: 6.7:1, 7.5:1, 5.4:1.
  final Color textSubtle;

  /// Text and icons on plum (16:1 light, 5.5:1 dark), and the switch knob.
  /// White in both themes.
  final Color onPlum;

  /// Secondary text on plum (9.3:1 light, 4.7:1 dark).
  final Color onPlumMuted;

  /// The accent where it sits on plum: the name and the coral confetti on the
  /// opened birthday card. In the app's own look coral in light (5.7:1) and a
  /// lighter coral in dark (3.3:1), where coral is only 2.0:1. A theme a group
  /// wears sets its own, at least 3:1 on its plum, because its accent can be
  /// too close to its plum to read there.
  final Color accentOnPrimary;

  /// Text and icons on coral (5.7:1 light, 6.8:1 dark). Dark ink in both
  /// themes.
  final Color onCoral;

  /// Text and icons on sunny (8.8:1 light, 10.4:1 dark). Dark ink in both
  /// themes.
  final Color onSunny;

  /// Text and icons on mint (6.1:1 light, 7.3:1 dark). Dark ink in both themes.
  final Color onMint;

  /// Ground for positive status: Going and Paid chips, the back-online banner,
  /// the thing you claimed on a bring list. A deep teal in dark.
  final Color mintTint;

  /// Text and icons on mint-tint (6.5:1 light, 8.1:1 dark). Money owed to you,
  /// on surface (7.6:1 light, 11.0:1 dark).
  final Color mintInk;

  /// Ground for needs-you status: Reply chips, the date tile of an event
  /// waiting on your answer, event type tags. A deep rust in dark.
  final Color coralTint;

  /// Text and icons on coral-tint (7.0:1 light, 8.1:1 dark).
  final Color coralInk;

  /// Ground for pending status: Maybe chips, birthday date tiles, the offline
  /// banner. A deep amber in dark.
  final Color sunnyTint;

  /// Text and icons on sunny-tint (7.2:1 light, 8.1:1 dark).
  final Color sunnyInk;

  /// Destructive actions and error text on surface (6.6:1 light, 7.5:1 dark)
  /// and bg (5.9:1 light, 8.3:1 dark); the error ring on a text field. Text on
  /// a danger fill is on-danger.
  final Color danger;

  /// Text on a danger fill (6.6:1 light, 8.3:1 dark). White in light, dark ink
  /// in dark.
  final Color onDanger;

  /// A member colour, the same in both themes. An avatar ground only: never a
  /// button, a chip or a status. Text on it is on-sky.
  final Color sky;

  /// The initial on sky (6.4:1 light, 7.6:1 dark). Dark ink in both themes.
  final Color onSky;

  /// A member colour, the same in both themes. An avatar ground only: never a
  /// button, a chip or a status. Text on it is on-rose.
  final Color rose;

  /// The initial on rose (7.5:1 light, 8.9:1 dark). Dark ink in both themes.
  final Color onRose;

  /// A member colour, the same in both themes. An avatar ground only: never a
  /// button, a chip or a status. Text on it is on-lime.
  final Color lime;

  /// The initial on lime (8.9:1 light, 10.5:1 dark). Dark ink in both themes.
  final Color onLime;

  /// A member colour, the same in both themes. An avatar ground only: never a
  /// button, a chip or a status. Text on it is on-peach.
  final Color peach;

  /// The initial on peach (9.4:1 light, 11.1:1 dark). Dark ink in both themes.
  final Color onPeach;

  /// A member colour, the same in both themes. An avatar ground only: never a
  /// button, a chip or a status. Text on it is on-berry.
  final Color berry;

  /// The initial on berry (4.9:1 in both themes). White in both themes.
  final Color onBerry;

  /// A member colour, the same in both themes. An avatar ground only: never a
  /// button, a chip or a status. Text on it is on-ocean.
  final Color ocean;

  /// The initial on ocean (4.9:1 in both themes). White in both themes.
  final Color onOcean;

  /// A member colour, the same in both themes. An avatar ground only: never a
  /// button, a chip or a status. Text on it is on-pine.
  final Color pine;

  /// The initial on pine (5.3:1 in both themes). White in both themes.
  final Color onPine;

  /// A member colour, the same in both themes. An avatar ground only: never a
  /// button, a chip or a status. Text on it is on-cocoa.
  final Color cocoa;

  /// The initial on cocoa (5.8:1 in both themes). White in both themes.
  final Color onCocoa;

  /// A member colour, the same in both themes. An avatar ground only: never a
  /// button, a chip or a status. Text on it is on-slate.
  final Color slate;

  /// The initial on slate (5.3:1 light, 6.3:1 dark). Dark ink in both themes.
  final Color onSlate;

  /// A member colour, the same in both themes. An avatar ground only: never a
  /// button, a chip or a status. Text on it is on-butter.
  final Color butter;

  /// The initial on butter (12.3:1 light, 14.6:1 dark). Dark ink in both
  /// themes.
  final Color onButter;

  /// A member colour: the original plum, whatever theme a group wears. An
  /// avatar ground only: never a button, a chip or a status. Text on it is
  /// on-plum.
  final Color memberPlum;

  /// A member colour and the fill of the heart reaction: the original coral,
  /// the same in both themes and whatever theme a group wears. Never a button,
  /// a chip or a status. Text on it is on-member-coral.
  final Color memberCoral;

  /// The initial on member-coral (5.7:1 light, 6.8:1 dark). Dark ink in both
  /// themes, whatever theme a group wears.
  final Color onMemberCoral;

  /// A member colour: the original lavender, whatever theme a group wears. An
  /// avatar ground only: never a button, a chip or a status. Text on it is
  /// on-member-lavender.
  final Color memberLavender;

  /// The initial on member-lavender (9.3:1 light, 6.7:1 dark), whatever theme a
  /// group wears.
  final Color onMemberLavender;

  /// Dim layer behind sheets and menus.
  final Color scrim;

  /// The light theme.
  static const light = AppColors(
    plum: Color(0xFF2A1745),
    coral: Color(0xFFFF6B4A),
    sunny: Color(0xFFFFB000),
    mint: Color(0xFF00B3A4),
    lavender: Color(0xFFCDBFE3),
    bg: Color(0xFFF4F1F8),
    surface: Color(0xFFFFFFFF),
    fill: Color(0xFFE9E2F2),
    border: Color(0xFFEFE9F5),
    outline: Color(0x00FFFFFF),
    raised: Color(0xFFFFFFFF),
    text: Color(0xFF2A1745),
    textMuted: Color(0xFF5B4A72),
    textSubtle: Color(0xFF6B5F80),
    onPlum: Color(0xFFFFFFFF),
    onPlumMuted: Color(0xFFCDBFE3),
    accentOnPrimary: Color(0xFFFF6B4A),
    onCoral: Color(0xFF2A1745),
    onSunny: Color(0xFF2A1745),
    onMint: Color(0xFF2A1745),
    mintTint: Color(0xFFD6F3F0),
    mintInk: Color(0xFF0B5E57),
    coralTint: Color(0xFFFFE4DD),
    coralInk: Color(0xFF8A2E17),
    sunnyTint: Color(0xFFFFF1CC),
    sunnyInk: Color(0xFF6B4A00),
    danger: Color(0xFFB42318),
    onDanger: Color(0xFFFFFFFF),
    sky: Color(0xFF4AA8FF),
    onSky: Color(0xFF2A1745),
    rose: Color(0xFFFF8FB1),
    onRose: Color(0xFF2A1745),
    lime: Color(0xFF9BD13B),
    onLime: Color(0xFF2A1745),
    peach: Color(0xFFF6B98A),
    onPeach: Color(0xFF2A1745),
    berry: Color(0xFFC2388F),
    onBerry: Color(0xFFFFFFFF),
    ocean: Color(0xFF1F6FD6),
    onOcean: Color(0xFFFFFFFF),
    pine: Color(0xFF1F7A4D),
    onPine: Color(0xFFFFFFFF),
    cocoa: Color(0xFF8A5A3C),
    onCocoa: Color(0xFFFFFFFF),
    slate: Color(0xFF8A94A8),
    onSlate: Color(0xFF2A1745),
    butter: Color(0xFFF7E27A),
    onButter: Color(0xFF2A1745),
    memberPlum: Color(0xFF2A1745),
    memberCoral: Color(0xFFFF6B4A),
    onMemberCoral: Color(0xFF2A1745),
    memberLavender: Color(0xFFCDBFE3),
    onMemberLavender: Color(0xFF2A1745),
    scrim: Color(0x592A1745),
  );

  /// The dark theme.
  static const dark = AppColors(
    plum: Color(0xFF7250D3),
    coral: Color(0xFFFF6B4A),
    sunny: Color(0xFFFFB000),
    mint: Color(0xFF00B3A4),
    lavender: Color(0xFF5C4792),
    bg: Color(0xFF140B22),
    surface: Color(0xFF20143A),
    fill: Color(0xFF34264F),
    border: Color(0xFF45356A),
    outline: Color(0xFF45356A),
    raised: Color(0xFF4A3A70),
    text: Color(0xFFF4EFFA),
    textMuted: Color(0xFFC0B3D7),
    textSubtle: Color(0xFFA99CC3),
    onPlum: Color(0xFFFFFFFF),
    onPlumMuted: Color(0xFFF0E9FC),
    accentOnPrimary: Color(0xFFFFB5A4),
    onCoral: Color(0xFF140B22),
    onSunny: Color(0xFF140B22),
    onMint: Color(0xFF140B22),
    mintTint: Color(0xFF0D3A36),
    mintInk: Color(0xFF7DE0D5),
    coralTint: Color(0xFF4C2017),
    coralInk: Color(0xFFFFB5A4),
    sunnyTint: Color(0xFF483600),
    sunnyInk: Color(0xFFFFD261),
    danger: Color(0xFFFF8A78),
    onDanger: Color(0xFF140B22),
    sky: Color(0xFF4AA8FF),
    onSky: Color(0xFF140B22),
    rose: Color(0xFFFF8FB1),
    onRose: Color(0xFF140B22),
    lime: Color(0xFF9BD13B),
    onLime: Color(0xFF140B22),
    peach: Color(0xFFF6B98A),
    onPeach: Color(0xFF140B22),
    berry: Color(0xFFC2388F),
    onBerry: Color(0xFFFFFFFF),
    ocean: Color(0xFF1F6FD6),
    onOcean: Color(0xFFFFFFFF),
    pine: Color(0xFF1F7A4D),
    onPine: Color(0xFFFFFFFF),
    cocoa: Color(0xFF8A5A3C),
    onCocoa: Color(0xFFFFFFFF),
    slate: Color(0xFF8A94A8),
    onSlate: Color(0xFF140B22),
    butter: Color(0xFFF7E27A),
    onButter: Color(0xFF140B22),
    memberPlum: Color(0xFF7250D3),
    memberCoral: Color(0xFFFF6B4A),
    onMemberCoral: Color(0xFF140B22),
    memberLavender: Color(0xFF5C4792),
    onMemberLavender: Color(0xFFF4EFFA),
    scrim: Color(0x8C000000),
  );

  @override
  AppColors copyWith({
    Color? plum,
    Color? coral,
    Color? sunny,
    Color? mint,
    Color? lavender,
    Color? bg,
    Color? surface,
    Color? fill,
    Color? border,
    Color? outline,
    Color? raised,
    Color? text,
    Color? textMuted,
    Color? textSubtle,
    Color? onPlum,
    Color? onPlumMuted,
    Color? accentOnPrimary,
    Color? onCoral,
    Color? onSunny,
    Color? onMint,
    Color? mintTint,
    Color? mintInk,
    Color? coralTint,
    Color? coralInk,
    Color? sunnyTint,
    Color? sunnyInk,
    Color? danger,
    Color? onDanger,
    Color? sky,
    Color? onSky,
    Color? rose,
    Color? onRose,
    Color? lime,
    Color? onLime,
    Color? peach,
    Color? onPeach,
    Color? berry,
    Color? onBerry,
    Color? ocean,
    Color? onOcean,
    Color? pine,
    Color? onPine,
    Color? cocoa,
    Color? onCocoa,
    Color? slate,
    Color? onSlate,
    Color? butter,
    Color? onButter,
    Color? memberPlum,
    Color? memberCoral,
    Color? onMemberCoral,
    Color? memberLavender,
    Color? onMemberLavender,
    Color? scrim,
  }) {
    return AppColors(
      plum: plum ?? this.plum,
      coral: coral ?? this.coral,
      sunny: sunny ?? this.sunny,
      mint: mint ?? this.mint,
      lavender: lavender ?? this.lavender,
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      fill: fill ?? this.fill,
      border: border ?? this.border,
      outline: outline ?? this.outline,
      raised: raised ?? this.raised,
      text: text ?? this.text,
      textMuted: textMuted ?? this.textMuted,
      textSubtle: textSubtle ?? this.textSubtle,
      onPlum: onPlum ?? this.onPlum,
      onPlumMuted: onPlumMuted ?? this.onPlumMuted,
      accentOnPrimary: accentOnPrimary ?? this.accentOnPrimary,
      onCoral: onCoral ?? this.onCoral,
      onSunny: onSunny ?? this.onSunny,
      onMint: onMint ?? this.onMint,
      mintTint: mintTint ?? this.mintTint,
      mintInk: mintInk ?? this.mintInk,
      coralTint: coralTint ?? this.coralTint,
      coralInk: coralInk ?? this.coralInk,
      sunnyTint: sunnyTint ?? this.sunnyTint,
      sunnyInk: sunnyInk ?? this.sunnyInk,
      danger: danger ?? this.danger,
      onDanger: onDanger ?? this.onDanger,
      sky: sky ?? this.sky,
      onSky: onSky ?? this.onSky,
      rose: rose ?? this.rose,
      onRose: onRose ?? this.onRose,
      lime: lime ?? this.lime,
      onLime: onLime ?? this.onLime,
      peach: peach ?? this.peach,
      onPeach: onPeach ?? this.onPeach,
      berry: berry ?? this.berry,
      onBerry: onBerry ?? this.onBerry,
      ocean: ocean ?? this.ocean,
      onOcean: onOcean ?? this.onOcean,
      pine: pine ?? this.pine,
      onPine: onPine ?? this.onPine,
      cocoa: cocoa ?? this.cocoa,
      onCocoa: onCocoa ?? this.onCocoa,
      slate: slate ?? this.slate,
      onSlate: onSlate ?? this.onSlate,
      butter: butter ?? this.butter,
      onButter: onButter ?? this.onButter,
      memberPlum: memberPlum ?? this.memberPlum,
      memberCoral: memberCoral ?? this.memberCoral,
      onMemberCoral: onMemberCoral ?? this.onMemberCoral,
      memberLavender: memberLavender ?? this.memberLavender,
      onMemberLavender: onMemberLavender ?? this.onMemberLavender,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      plum: Color.lerp(plum, other.plum, t)!,
      coral: Color.lerp(coral, other.coral, t)!,
      sunny: Color.lerp(sunny, other.sunny, t)!,
      mint: Color.lerp(mint, other.mint, t)!,
      lavender: Color.lerp(lavender, other.lavender, t)!,
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      fill: Color.lerp(fill, other.fill, t)!,
      border: Color.lerp(border, other.border, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      raised: Color.lerp(raised, other.raised, t)!,
      text: Color.lerp(text, other.text, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textSubtle: Color.lerp(textSubtle, other.textSubtle, t)!,
      onPlum: Color.lerp(onPlum, other.onPlum, t)!,
      onPlumMuted: Color.lerp(onPlumMuted, other.onPlumMuted, t)!,
      accentOnPrimary: Color.lerp(accentOnPrimary, other.accentOnPrimary, t)!,
      onCoral: Color.lerp(onCoral, other.onCoral, t)!,
      onSunny: Color.lerp(onSunny, other.onSunny, t)!,
      onMint: Color.lerp(onMint, other.onMint, t)!,
      mintTint: Color.lerp(mintTint, other.mintTint, t)!,
      mintInk: Color.lerp(mintInk, other.mintInk, t)!,
      coralTint: Color.lerp(coralTint, other.coralTint, t)!,
      coralInk: Color.lerp(coralInk, other.coralInk, t)!,
      sunnyTint: Color.lerp(sunnyTint, other.sunnyTint, t)!,
      sunnyInk: Color.lerp(sunnyInk, other.sunnyInk, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      onDanger: Color.lerp(onDanger, other.onDanger, t)!,
      sky: Color.lerp(sky, other.sky, t)!,
      onSky: Color.lerp(onSky, other.onSky, t)!,
      rose: Color.lerp(rose, other.rose, t)!,
      onRose: Color.lerp(onRose, other.onRose, t)!,
      lime: Color.lerp(lime, other.lime, t)!,
      onLime: Color.lerp(onLime, other.onLime, t)!,
      peach: Color.lerp(peach, other.peach, t)!,
      onPeach: Color.lerp(onPeach, other.onPeach, t)!,
      berry: Color.lerp(berry, other.berry, t)!,
      onBerry: Color.lerp(onBerry, other.onBerry, t)!,
      ocean: Color.lerp(ocean, other.ocean, t)!,
      onOcean: Color.lerp(onOcean, other.onOcean, t)!,
      pine: Color.lerp(pine, other.pine, t)!,
      onPine: Color.lerp(onPine, other.onPine, t)!,
      cocoa: Color.lerp(cocoa, other.cocoa, t)!,
      onCocoa: Color.lerp(onCocoa, other.onCocoa, t)!,
      slate: Color.lerp(slate, other.slate, t)!,
      onSlate: Color.lerp(onSlate, other.onSlate, t)!,
      butter: Color.lerp(butter, other.butter, t)!,
      onButter: Color.lerp(onButter, other.onButter, t)!,
      memberPlum: Color.lerp(memberPlum, other.memberPlum, t)!,
      memberCoral: Color.lerp(memberCoral, other.memberCoral, t)!,
      onMemberCoral: Color.lerp(onMemberCoral, other.onMemberCoral, t)!,
      memberLavender: Color.lerp(memberLavender, other.memberLavender, t)!,
      onMemberLavender: Color.lerp(onMemberLavender, other.onMemberLavender, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}
