import '../../../l10n/generated/app_localizations.dart';
import '../pass/group_pass.dart';
import 'pass_days.dart';

/// The line under Rounds+ on its row in Group settings, while the group
/// has it: who it is on, and what happens next (V2PlusManageOn,
/// V2PlusManageMember). Null when [pass] says neither.
///
/// While Apple tries a failed payment again only the buyer is told
/// anything of it: everyone else reads who it is on.
String? plusRowLine(AppLocalizations strings, GroupPass pass, PassDays days) {
  if (!pass.state.isOn) return null;
  final until = pass.until;
  final day = until == null ? null : days.full(until);
  final grace = pass.state == PassState.grace;
  if (pass.isBuyer) {
    if (day == null) return strings.plusPassRowYou;
    if (grace) return strings.plusPassRowYouStays(day);
    return pass.renews
        ? strings.plusPassRowYouRenews(day)
        : strings.plusPassRowYouEnds(day);
  }
  final name = pass.buyerName;
  if (name == null) return day == null ? null : strings.plusPassRowEnds(day);
  if (day == null || grace) return strings.plusPassRowOther(name);
  return pass.renews
      ? strings.plusPassRowOtherRenews(name, day)
      : strings.plusPassRowOtherEnds(name, day);
}
