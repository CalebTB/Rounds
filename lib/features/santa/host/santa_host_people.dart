import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../crew/crew_group.dart';
import '../../crew/name_sort_key.dart';
import '../models/santa_pair.dart';

/// The people host setup names, by their ids: each one's name as setup
/// says it, "You" for the host, and their face, from the group's members
/// (`crewGroupProvider`). Someone the group no longer has is "Someone".
class SantaHostPeople {
  SantaHostPeople({
    required this.crew,
    required this.personId,
    required this.strings,
  });

  /// The group, or null while it hasn't loaded.
  final CrewGroup? crew;

  /// The signed-in person: the host.
  final String personId;
  final AppLocalizations strings;

  CrewMember? _member(String id) => crew?.member(id);

  bool isYou(String id) => id == personId;

  /// [id]'s name as setup says it: "You" for the host.
  String nameOf(String id) {
    if (isYou(id)) return strings.santaHostYou;
    return _member(id)?.firstName ?? strings.santaHostSomeone;
  }

  /// [id]'s face.
  AvatarPerson faceOf(String id) {
    final member = _member(id);
    return (
      name: member?.firstName ?? strings.santaHostSomeone,
      color: member == null
          ? AvatarColor.lavender
          : AvatarColor.forJoinOrder(member.joinOrder),
      photo: null,
      id: member?.id,
    );
  }

  /// [ids] as the pair sheet lists them: you first, then everyone else by
  /// name, as MvpSantaPair draws them.
  List<String> youFirst(Iterable<String> ids) {
    final others = [
      for (final id in ids)
        if (!isYou(id)) id,
    ]..sort((a, b) => nameSortKey(nameOf(a)).compareTo(nameSortKey(nameOf(b))));
    return [if (ids.any(isYou)) personId, ...others];
  }

  /// [pair]'s two names, "Jordan and Dana", "You" first when you are in it.
  String pairNames(SantaPair pair) {
    final (first, second) = isYou(pair.b) ? (pair.b, pair.a) : (pair.a, pair.b);
    return strings.santaHostPairNames(nameOf(first), nameOf(second));
  }
}
