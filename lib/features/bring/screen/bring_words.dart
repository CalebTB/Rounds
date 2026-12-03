import '../../../l10n/generated/app_localizations.dart';
import '../models/bring_list.dart';

/// The bring list's line under its title and its note under the tiles, for
/// who is looking and what the list holds (MvpBring, MvpBringEmpty,
/// MvpBringHost, MvpBringMine). The first that fits wins: an empty list,
/// then something you claim, then the host, then everyone else.
///
/// Once you claim something the foot is the host's if you host, since
/// removing a friend's thing still tells them.
({String line, String foot}) bringWords(
  AppLocalizations strings,
  BringList list,
) {
  final claimed = list.claimed;
  final total = list.total;
  if (list.isEmpty) {
    return (line: strings.bringLineEmpty, foot: strings.bringEmptyFoot);
  }
  final mine = list.mine;
  if (mine != null) {
    return (
      line: strings.bringLineMine(claimed, total, mine.label),
      foot: list.isHost ? strings.bringFootHost : strings.bringFootMine,
    );
  }
  if (list.isHost) {
    return (
      line: strings.bringLineHost(claimed, total),
      foot: strings.bringFootHost,
    );
  }
  return (line: strings.bringLine(claimed, total), foot: strings.bringFoot);
}
