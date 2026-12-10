import '../../../l10n/generated/app_localizations.dart';
import '../../money/pay_links.dart';

/// The line under a one-off's Profile and pay links (V2OneOffSettings):
/// your first name and the pay links you have, "Caleb · Venmo, Cash App",
/// or your name alone with none. Null until your name is read.
String? oneOffProfileLine(
  AppLocalizations strings, {
  required String? firstName,
  required PayLinks? links,
}) {
  if (firstName == null) return null;
  final names = [
    if (links?.venmo != null) strings.settlePayVenmo,
    if (links?.cashApp != null) strings.settlePayCashApp,
    if (links?.zelle != null) strings.settlePayZelle,
  ];
  if (names.isEmpty) return firstName;
  return strings.oneOffSettingsProfileDetail(
    firstName,
    names.reduce(strings.listNext),
  );
}
