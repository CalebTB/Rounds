import '../../l10n/generated/app_localizations.dart';

/// The app icons a person can have on their Home Screen (plus-2 Part B;
/// Caleb's five, Dec 25, 2026): the one everyone has, and the five that
/// come with Rounds+.
enum AppIconChoice {
  standard(null, 'standard'),
  coral('AppIconCoral', 'coral'),
  mono('AppIconMono', 'mono'),
  party('AppIconParty', 'party'),
  daylight('AppIconDaylight', 'daylight'),
  midnight('AppIconMidnight', 'midnight');

  const AppIconChoice(this.phoneName, this._art);

  /// The name the phone knows it by: its icon file in the iPhone app
  /// (`ios/Runner/`). Null for [standard], the app's first icon.
  final String? phoneName;

  final String _art;

  /// Its picture for the picker's rows, as it looks on a light Home
  /// Screen.
  String get asset => 'assets/app_icons/$_art.svg';

  /// Whether it comes with Rounds+: all but [standard].
  bool get withPlus => this != standard;

  /// Its name, as the picker and Settings say it.
  String label(AppLocalizations strings) => switch (this) {
    standard => strings.appIconStandard,
    coral => strings.appIconCoral,
    mono => strings.appIconMono,
    party => strings.appIconParty,
    daylight => strings.appIconDaylight,
    midnight => strings.appIconMidnight,
  };

  /// The choice the phone calls [phoneName]. A name the app doesn't know,
  /// as an icon from a later version would be, is null.
  static AppIconChoice? named(String? phoneName) {
    for (final choice in values) {
      if (choice.phoneName == phoneName) return choice;
    }
    return null;
  }
}
