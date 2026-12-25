import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_room.dart';
import '../crew/crew_group.dart';
import '../events/event_card_opener.dart';
import '../events/events_failure.dart';
import '../events/rsvp_response.dart';
import 'card_settle.dart';
import 'chat_card_event.dart';
import 'chat_cards_providers.dart';
import 'event_live_card.dart';
import 'gone_live_card.dart';
import 'host_row.dart';
import 'live_card_skeleton.dart';
import 'poll_live_card.dart';

export 'live_card_skeleton.dart' show LiveCardKind;

/// The live card for one event in a chat (Chat piece 5): the event card
/// (V2ChatCardRsvp) while it is open, the date poll card (V2ChatCardPoll)
/// while it is polling, and dimmed (V2ChatCardGone) once cancelled. Read
/// with the messages it is in and kept while the chat is open
/// (`ChatRoomCards`), and kept live while it shows (`chatCardProvider`).
///
/// While the card is being read it shows its skeleton, at its full size
/// (`LiveCardSkeleton`), and its words crossfade in over it (Motion 51,
/// `CardSettle`). For good when the reader can't see the event, and until
/// the next read when it couldn't be read, it shows [fallback]: the grey
/// line it stands in for. A poll turns into its event in place with Motion
/// 42's crossfade.
///
/// An answer or a vote shows at once and saves behind; if it didn't go
/// through, the card goes back and a toast says so, with Retry. Open goes
/// to the event's page in [openIn], or in the tab the chat was opened
/// from.
class LiveCard extends ConsumerWidget {
  const LiveCard({
    super.key,
    required this.room,
    required this.eventId,
    required this.kind,
    required this.makerId,
    required this.makerName,
    required this.time,
    required this.crew,
    required this.viewerId,
    required this.fallback,
    this.openIn,
    this.hostMade = false,
  });

  /// The chat it shows in. From a crew chat, Open grows the card into its
  /// event's page over the chat, with no tab bar, and Back shrinks it into
  /// the card again (`EventCardOpener.overCrewChat`, Motion 14; Caleb, Dec
  /// 15).
  final ChatRoom room;
  final String eventId;
  final LiveCardKind kind;

  /// Who made it, and their name when it was made: "Sam made an event".
  final String? makerId;
  final String? makerName;

  /// When it was made, as the thread words a time; null leaves it out.
  final String? time;

  /// The group whose members' names and faces show, when it is read.
  final CrewGroup? crew;
  final String? viewerId;
  final Widget fallback;

  /// The tab to open the event in, or null for the chat's own.
  final String? openIn;

  /// True when the event's host made it, as from a headcount, whose card
  /// message doesn't say who: the card's own host is named.
  final bool hostMade;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kept = ref.watch(chatCardProvider(_key));
    final (key, shown) = switch (kept) {
      null => (_skeleton, LiveCardSkeleton(kind: kind)),
      (card: null) => ('line', fallback),
      (:final card?) => _card(context, ref, card),
    };
    return CardSettle(
      standsIn: key == _skeleton,
      child: KeyedSubtree(key: ValueKey(key), child: shown),
    );
  }

  static const _skeleton = 'skeleton';

  ChatCardKey get _key => (room: room, eventId: eventId);

  (String, Widget) _card(
    BuildContext context,
    WidgetRef ref,
    ChatCardEvent card,
  ) {
    final words = AppLocalizations.of(context);
    final zone = ref.watch(phoneTimeZoneProvider);
    final today = CalendarDay.of(
      zone.wallClock(ref.watch(clockProvider).now()),
    );
    final name = hostMade
        ? _name(words, card.hostId, null)
        : _name(words, makerId, makerName);
    final wasPoll = kind == LiveCardKind.poll;
    final groupId = switch (room) {
      GroupChatRoom(:final groupId) => groupId,
      EventChatRoom() => null,
    };

    /// The card with its Open: on a crew chat it grows into its event's
    /// page over the chat (`EventCardOpener.overCrewChat`).
    Widget opening(Widget Function(VoidCallback open) build) => groupId == null
        ? build(() => _open(context))
        : EventCardOpener.overCrewChat(
            groupId: groupId,
            eventId: eventId,
            radius: AppRadii.radiusLg,
            card: (context, open) => build(open),
          );
    switch (card.state) {
      case ChatCardState.cancelled:
        final pollGone = wasPoll && card.start == null;
        return (
          'gone',
          GoneLiveCard(
            maker: pollGone
                ? words.chatCardStartedDatePoll(name)
                : words.chatCardMadeEvent(name),
            title: card.title,
            why: pollGone ? words.chatCardPollGone : words.chatCardCancelled,
          ),
        );
      case ChatCardState.polling:
        return (
          'poll',
          opening(
            (open) => PollLiveCard(
              card: card,
              maker: words.chatCardStartedDatePoll(name),
              time: time,
              zone: zone,
              today: today,
              hostName: card.hostId == viewerId
                  ? null
                  : _name(words, card.hostId, null),
              onVote: (optionId, available) =>
                  unawaited(_vote(context, ref, optionId, available)),
              onOpen: open,
            ),
          ),
        );
      case ChatCardState.open:
        return (
          'event',
          opening(
            (open) => EventLiveCard(
              card: card,
              // A date poll that became its event still says who started it.
              maker: wasPoll
                  ? words.chatCardStartedDatePoll(name)
                  : words.chatCardMadeEvent(name),
              time: time,
              zone: zone,
              // A face shows the person's own initial, yours too.
              faceOf: (id) => (
                name: crew?.member(id)?.firstName ?? words.santaSomeoneWhoLeft,
                color: AvatarColor.forPerson(id),
                photo: null,
                id: id,
              ),
              onAnswer: (response) =>
                  unawaited(_answer(context, ref, response)),
              onOpen: open,
              below: HostRow(event: card, viewerId: viewerId),
            ),
          ),
        );
    }
  }

  /// "You" for the reader, else a member's first name, else [kept], the
  /// name the server kept, else "Someone who left".
  String _name(AppLocalizations words, String? personId, String? kept) {
    if (personId != null && personId == viewerId) return words.chatYou;
    final member = personId == null ? null : crew?.member(personId);
    return member?.firstName ?? kept ?? words.santaSomeoneWhoLeft;
  }

  Future<void> _answer(
    BuildContext context,
    WidgetRef ref,
    RsvpResponse response,
  ) async {
    final toasts = ToastHost.maybeOf(context);
    final failed = AppLocalizations.of(context).eventRsvpFailed;
    final problem = await ref
        .read(chatCardProvider(_key).notifier)
        .answer(response);
    if (!_saysSo(problem)) return;
    toasts?.show(
      AppToastMessage.problem(
        failed,
        onRetry: () {
          if (context.mounted) unawaited(_answer(context, ref, response));
        },
      ),
    );
  }

  Future<void> _vote(
    BuildContext context,
    WidgetRef ref,
    String optionId,
    bool available,
  ) async {
    final toasts = ToastHost.maybeOf(context);
    final failed = AppLocalizations.of(context).pollVoteFailed;
    final problem = await ref
        .read(chatCardProvider(_key).notifier)
        .vote(optionId, available: available);
    if (!_saysSo(problem)) return;
    toasts?.show(
      AppToastMessage.problem(
        failed,
        onRetry: () {
          if (context.mounted) {
            unawaited(_vote(context, ref, optionId, available));
          }
        },
      ),
    );
  }

  /// Whether a problem needs a toast. A cancel, a pick or an event gone
  /// meanwhile needs none: the card, read again, shows it.
  static bool _saysSo(EventsProblem? problem) => switch (problem) {
    null ||
    EventsProblem.cancelled ||
    EventsProblem.pollClosed ||
    EventsProblem.polling ||
    EventsProblem.notFound => false,
    _ => true,
  };

  /// The event's page, in [openIn] or the tab the chat was opened from:
  /// Crew, Events, or else Home (Motion 14).
  void _open(BuildContext context) {
    final path = GoRouter.of(
      context,
    ).routerDelegate.currentConfiguration.uri.path;
    final tab =
        openIn ??
        [AppRoutes.crew, AppRoutes.events].where(path.startsWith).firstOrNull ??
        AppRoutes.home;
    context.go(AppRoutes.eventOn(tab, eventId));
  }
}
