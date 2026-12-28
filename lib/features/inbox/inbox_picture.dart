import 'package:material_ui/material_ui.dart';

import '../../core/pushes/push_kind.dart';
import '../../core/widgets/widgets.dart';
import '../crew/crew_group.dart';
import 'inbox_item.dart';

/// A row's picture (MvpInbox): the face of whoever did it, in their colour
/// by the order they joined the group (Avatar README), as on the Crew tab.
/// Someone who has left keeps their name's initial on `lavender`, as Secret
/// Santa shows a match who left.
///
/// A row with nobody behind it, a reminder, has the calendar on a `bg`
/// tile instead, as MvpNotify draws its reminder row. No board draws a
/// reminder in the list. An automatic nudge (nudges-1) has nobody behind
/// it either, and has the bell, as Who hasn't's Automatic nudges row does.
/// An ask for photos (photos-2) has the camera, as its card in the chat.
class InboxPicture extends StatelessWidget {
  const InboxPicture({
    super.key,
    required this.item,
    required this.crew,
    required this.someone,
  });

  final InboxItem item;
  final CrewGroup crew;

  /// The name for an actor whose name wasn't kept ("Someone").
  final String someone;

  @override
  Widget build(BuildContext context) {
    if (item.kind == PushKind.reminder) {
      return const AppRowIcon(AppIcons.calendar);
    }
    if (item.nudge == InboxNudge.autoAnswer ||
        item.nudge == InboxNudge.autoOther) {
      return const AppRowIcon(AppIcons.bell);
    }
    if (item.kind == PushKind.photoAsk) {
      return const AppRowIcon(AppIcons.camera);
    }
    final actorId = item.actorId;
    final member = actorId == null ? null : crew.member(actorId);
    return AppAvatar(
      name: member?.firstName ?? item.actorName ?? someone,
      color: member == null
          ? AvatarColor.lavender
          : AvatarColor.forPerson(member.id),
      personId: actorId,
    );
  }
}
