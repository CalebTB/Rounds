import '../../../core/config/app_config.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Signing's sentences, put together from the strings file.
extension SignWords on AppLocalizations {
  /// Everyone in [names], in that order: "Alex", "Alex and Tess",
  /// "Alex, Dana and Tess". Nobody left out.
  String signNames(List<String> names) {
    if (names.isEmpty) throw ArgumentError.value(names, 'names', 'empty');
    if (names.length == 1) return names.single;
    var list = names.first;
    for (final next in names.sublist(1, names.length - 1)) {
      list = birthdaySignNamesMore(list, next);
    }
    return birthdaySignNamesPair(list, names.last);
  }

  /// "Still to sign: Alex and Tess. Rounds reminds them the day before."
  /// (V2BdayCardSigned); from the day before on, when the reminder has
  /// gone or is about to, only who is left.
  String stillToSign(List<String> names, {required bool reminded}) => reminded
      ? birthdaySignStillToSignNow(signNames(names))
      : birthdaySignStillToSign(signNames(names), AppConfig.appName);
}
