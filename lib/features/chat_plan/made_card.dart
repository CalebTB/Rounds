import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/time_zone_provider.dart';
import '../../core/setup/setup_gate.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_line.dart';
import '../chat/chat_room.dart';
import '../chat/chat_rows.dart';
import '../chat_cards/live_card.dart';
import '../crew/crew_providers.dart';
import '../event/event_when_words.dart';
import '../events/events_providers.dart';
import 'card_landing.dart';

/// What the thread shows for a plan made from a message (Chat pieces 4
/// and 5). From piece 5, an `event_made` or `poll_started` line the reader
/// can see the event of shows only as its live card (`LiveCard`:
/// V2ChatCardRsvp, V2ChatCardPoll, V2ChatCardGone), under the message it
/// came from, with a skeleton while it is read (Chat piece 7). Anything
/// else shows [line]. So does an event the reader can't see (a circle's
/// they aren't in), with no name and no link, and one whose card couldn't
/// be read.
///
/// On the phone that made it, the card takes the landing (`CardLanding`).
///
/// Bring list items and costs stay grey lines (Caleb, Dec 14).
class MadeCard extends ConsumerWidget {
  const MadeCard({
    super.key,
    required this.row,
    required this.viewerId,
    required this.line,
  });

  final ChatMadeRow row;

  /// The signed-in person.
  final String? viewerId;

  /// The grey line (`MadeLineText`), for whatever has no card.
  final Widget line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final made = row.line;
    final kind = switch (made.made) {
      ChatMade.event => LiveCardKind.event,
      ChatMade.poll => LiveCardKind.poll,
      ChatMade.bring || ChatMade.cost => null,
    };
    if (kind == null) return line;
    final message = row.message;
    final zone = ref.watch(phoneTimeZoneProvider);
    final groupId = switch (message.room) {
      GroupChatRoom(:final groupId) => groupId,
      EventChatRoom(:final eventId) =>
        ref.watch(eventDetailProvider(eventId)).value?.event.groupId ??
            ref.watch(currentGroupIdProvider),
    };
    final crew = groupId == null
        ? null
        : ref.watch(crewGroupProvider(groupId)).value;
    return CardLanding(
      sourceId: made.sourceId,
      own: made.actorId != null && made.actorId == viewerId,
      child: LiveCard(
        room: message.room,
        eventId: made.madeId,
        kind: kind,
        makerId: made.actorId,
        makerName: made.actorName,
        time: AppLocalizations.of(context).eventClockTime(
          zone.wallClock(message.sentAt),
          twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
        ),
        crew: crew,
        viewerId: viewerId,
        fallback: line,
      ),
    );
  }
}
