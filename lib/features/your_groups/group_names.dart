import '../../l10n/generated/app_localizations.dart';

/// [names] as one line, as Your profile's Your groups row says them
/// (V2You): "The Usuals", "The Usuals and Roommates", "The Usuals, Work
/// Friends and Roommates". Empty for none.
String groupNamesLine(AppLocalizations strings, List<String> names) {
  if (names.length < 2) return names.firstOrNull ?? '';
  var start = names.first;
  for (final next in names.skip(1).take(names.length - 2)) {
    start = strings.yourGroupsNamesNext(start, next);
  }
  return strings.yourGroupsNamesLast(start, names.last);
}
