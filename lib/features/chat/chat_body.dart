import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/freshness.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/config/group_limits.dart';
import '../../core/config/group_limits_providers.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/pushes/chat_on_screen.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../crew/crew_providers.dart';
import '../events/events_failure.dart';
import '../events/events_providers.dart';
import '../chat_plan/start_in_crew_chat.dart';
import '../chat_poll/chat_poll_sheet.dart';
import '../headcount/ask_headcount_sheet.dart';
import '../photos/locked/open_rounds_plus.dart';
import '../search/search_from.dart';
import '../search/search_glass.dart';
import 'chat_add_button.dart';
import 'chat_add_items.dart';
import 'chat_card_view.dart';
import 'chat_composer.dart';
import 'chat_draft_offers.dart';
import 'chat_held_message.dart';
import 'chat_jump_glow.dart';
import 'chat_locked_line.dart';
import 'chat_message.dart';
import 'chat_notice_row.dart';
import 'chat_outbox_controller.dart';
import 'chat_past.dart';
import 'chat_people.dart';
import 'chat_place.dart';
import 'chat_providers.dart';
import 'chat_quote.dart';
import 'chat_reply_bar.dart';
import 'chat_rows.dart';
import 'chat_send_words.dart';
import 'chat_skeleton.dart';
import 'chat_thread.dart';
import 'chat_thread_controller.dart';
import 'chat_thread_view.dart';
import 'chat_top_bar.dart';
import 'chat_words.dart';
import 'crew_chat_empty.dart';
import 'event_chat_days.dart';
import 'live_chat.dart';

/// Event chat's screen under its toasts (MvpChat and its states): the top
/// bar, the offline banner (MvpChatOffline), the notice, the thread, and
/// the message box.
///
/// The thread's first load shows the skeleton after the quiet wait, and a
/// failed one, or one still running after 10 seconds, the error state with
/// Try again (`LoadView`); an event that isn't there, or that the person
/// can't see, offers the way back instead. With no messages it shows the
/// empty state (MvpChatEmpty). While it shows, the chat is heard live
/// (`liveChatProvider`, `WhileShown`), and it is the chat on screen
/// (`showingChatProvider`), so a push about it shows no banner.
///
/// A cancelled event's chat can still be read, but nothing can be posted
/// (Caleb, Dec 2): it has no message box. No board draws it, so nothing
/// stands in the box's place.
///
/// Chat piece 1: a swipe right on a message, or Reply in its hold menu,
/// raises the reply bar over the message box, and the message sent then
/// answers it; a reply's quote takes the thread to its original
/// (`ChatJump`). Typing @ offers the chat's people (`chatPeopleProvider`).
///
/// Chat piece 2: it shows the chat in [room]. What only an event's chat
/// has (its event, its notice, the way back to its event page) is read
/// from the room's event. A group's crew chat (V2CrewChat) has its own:
/// "Crew chat" over the group's name, back to "Crew", "Messages clear
/// after a year", and with nothing yet the group's drifting faces
/// (V2CrewChatEmpty). Either is the chat on screen while it shows, so a
/// push about it shows no banner.
///
/// Search piece 1: with Rounds+ a crew chat has the magnifying glass
/// beside its bell (V2SearchFromChat), and nothing in its place without
/// (V2SearchHiddenChat). A chat a search result opened ([foundId]) opens on
/// that message (V2SearchFoundCrew, V2SearchFoundEvent, Motion 77), however
/// old it is, its back reading "Search". Further back than the newest page
/// it shows that stretch of the past (`ChatThreadController.showAround`),
/// and the round arrow, or posting anything, crossfades it to today.
class ChatBody extends ConsumerStatefulWidget {
  const ChatBody({super.key, required this.room, this.foundId});

  /// The chat it shows.
  final ChatRoom room;

  /// The message a search result opened it for, by its id, or null.
  final String? foundId;

  @override
  ConsumerState<ChatBody> createState() => _ChatBodyState();
}

class _ChatBodyState extends ConsumerState<ChatBody> {
  /// Where the reader is in the thread, and the places they left, which
  /// may still be fading out.
  late ChatPlace _place = ChatPlace(foundId: widget.foundId);
  final _left = <ChatPlace>[];

  /// The thread this screen opened on an old message, to leave the past
  /// as it closes; null for a chat opened on its newest.
  ChatThreadController? _found;
  bool _goingNewest = false;

  /// What the chat last showed at its newest. A chat under the search that
  /// found something in it stays as it was while the screen over it shows
  /// its past.
  ChatThreadState? _atNewest;

  /// The message the next one sent answers, while the reply bar shows.
  ChatMessage? _replyTo;

  /// Set when a send was refused because the event is cancelled, before
  /// the event reads as cancelled.
  bool _refusedAsCancelled = false;

  /// The oldest message there is to read, once a read for the page before
  /// it found none: where a lapsed group's locked messages start. And
  /// whether such a read runs.
  String? _oldestReadId;
  bool _readingOlder = false;

  /// The day the locked line last named, kept so the line can fade away
  /// once nothing is locked; null until it has shown.
  DateTime? _lockedUntil;

  /// Whether a renewal unlocked this chat's older messages while it was
  /// open: they fade in as they come.
  bool _unlocked = false;

  ChatRoom get _room => widget.room;

  /// Words left for this chat's box from outside it, taken once as it
  /// opens (`ChatDraftOffers`).
  late final String? _offered = ref.read(chatDraftOffersProvider).take(_room);

  /// The event whose chat this is; null for a crew chat.
  String? get _eventId => _room.eventId;

  /// Whether the thread shows a stretch of the past.
  bool get _past => ref.read(chatThreadProvider(_room)).past;

  @override
  void initState() {
    super.initState();
    final thread = chatThreadProvider(_room);
    if (widget.foundId case final id?) {
      final found = ref
          .read(chatPastAsksProvider)
          .around(_room, () => ref.read(thread.notifier));
      _found = found;
      unawaited(_openOn(found, id));
    } else {
      // Opened over a screen that has it in the past, as from a push.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _past) {
          unawaited(ref.read(thread.notifier).showNewest());
        }
      });
    }
  }

  /// Opens the thread on the found message [id]. The result that was
  /// tapped has done so already (`openFoundMessage`); opened any other way
  /// it is read here, and when it can't be, the chat opens on its newest
  /// as any does.
  Future<void> _openOn(ChatThreadController thread, String id) async {
    final shown = ref.read(chatThreadProvider(_room)).thread?.messages;
    if (shown?.any((message) => message.id == id) ?? false) return;
    final found = await thread.showAround(id);
    if (!mounted || found == ChatFound.shown) return;
    thread.retry();
    if (found == ChatFound.gone) {
      ToastHost.maybeOf(context)?.show(
        AppToastMessage.confirm(AppLocalizations.of(context).searchMessageGone),
      );
    }
  }

  @override
  void dispose() {
    for (final place in [..._left, _place]) {
      place.dispose();
    }
    // Not while the screens are being taken down.
    if (_found case final thread?) scheduleMicrotask(thread.leavePast);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(freshnessProvider);
    final words = AppLocalizations.of(context);
    final read = ref.watch(chatThreadProvider(_room));
    if (!read.past) _atNewest = read;
    final found = widget.foundId != null;
    final state = found ? read : _atNewest ?? read;
    _place.holdsNewest(past: state.past);
    final eventId = _eventId;
    final detail = eventId == null
        ? null
        : ref.watch(eventDetailProvider(eventId));
    // A crew chat is its own group's; an event's chat is the selected one's.
    final groupId = _room.groupId ?? ref.watch(currentGroupIdProvider);
    // When the phone's copy of a crew chat clears (`ChatThreadController`):
    // the year here, and its group's limits while it shows ([_onScreen]).
    if (_room is GroupChatRoom) ref.watch(crewChatKeepDaysProvider);
    final crew = groupId == null ? null : ref.watch(crewGroupProvider(groupId));
    // What a crew chat's group keeps (limits-1); null for an event's chat
    // and until it is read, when the chat looks as a free group's does.
    final keep = _crewKeep(watch: true);
    final kept = keep?.isKept ?? _remembersPlus();
    _followLocks();
    final limits = ref.watch(chatLimitsProvider).value;
    final online = ref.watch(isOnlineProvider).value ?? true;
    final zone = ref.watch(phoneTimeZoneProvider);
    final now = ref.watch(clockProvider).now();
    final event = detail?.value?.event;
    // How long this event's chat is kept (photos-2); null until it is read.
    final days = event == null
        ? null
        : ref
              .watch(
                eventChatDaysProvider((
                  groupId: event.groupId,
                  endsAt: event.endsAt,
                )),
              )
              .value;
    final thread = state.thread;
    final readOnly = _refusedAsCancelled || (event?.isCancelled ?? false);
    final detailFailed = detail != null && detail.hasError && !detail.hasValue;
    final crewFailed = crew != null && crew.hasError && !crew.hasValue;
    final hasContent =
        thread != null &&
        (eventId == null || event != null) &&
        (crew?.hasValue ?? false);

    return WhileShown(
      listen: liveChatProvider(_room),
      child: _onScreen(
        child: LayoutBuilder(
          builder: (context, room) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ChatTopBar(
                back: found
                    ? words.searchBack
                    : eventId == null
                    ? words.tabCrew
                    : event?.title,
                title: eventId == null ? words.crewChatTitle : null,
                subtitle: eventId == null
                    ? crew?.value?.name
                    : found
                    ? event?.title
                    : null,
                glass: _glass(words),
                muted: thread?.muted ?? false,
                onBack: _back,
                onMute: thread == null ? null : () => _mute(!thread.muted),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, rest) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // At the largest text on a small phone the banner and the
                      // notice scroll in their own room, so the thread keeps some:
                      // no more than half of what the bar and the box leave.
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: min(
                            room.maxHeight *
                                ComponentAmounts.chatNoticesMaxShare,
                            rest.maxHeight / 2,
                          ),
                        ),
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Unfold(
                                open: !online,
                                child: ContentMargins(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: AppSpacing.space1,
                                    ),
                                    child: OfflineBanner.offline(
                                      waiting: words.chatOfflineDetail,
                                      oneLine: true,
                                    ),
                                  ),
                                ),
                              ),
                              if (eventId == null)
                                ChatNoticeRow(
                                  notice: (
                                    words: kept
                                        ? words.limitsChatKept
                                        : words.crewChatNotice,
                                    countingDown: false,
                                  ),
                                  kept: kept,
                                  muted: thread?.muted ?? false,
                                )
                              else if (event != null &&
                                  (thread != null || limits != null))
                                ChatNoticeRow(
                                  notice: days == null || event.isCancelled
                                      ? null
                                      : words.chatNotice(
                                          endsAt: event.endsAt,
                                          now: now,
                                          keepDays: days.keepDays,
                                          warnDays: days.warnDays,
                                          zone: zone,
                                        ),
                                  muted: thread?.muted ?? false,
                                ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: LoadView(
                          hasContent: hasContent,
                          failed: state.failed || detailFailed || crewFailed,
                          working:
                              state.working ||
                              (detail?.isLoading ?? false) ||
                              (crew?.isLoading ?? false),
                          content: (context) => _thread(
                            context,
                            thread: thread!,
                            past: state.past,
                            crew: crew!.requireValue,
                            keep: keep,
                            kept: kept,
                            zone: zone,
                            now: now,
                            readOnly: readOnly,
                          ),
                          loading: (context) => const ChatSkeleton(),
                          failure:
                              (
                                context, {
                                required onRetry,
                                required retrying,
                              }) => AppCenteredBody(
                                child: _isNotFound(detail?.error)
                                    ? ErrorState.wayBack(
                                        title: words.chatNotFoundTitle,
                                        message: words.eventNotFoundMessage,
                                        backLabel: words.eventNotFoundBack(
                                          _tabTitle(words),
                                        ),
                                        onBack: () => context.go(_tabRoot()),
                                      )
                                    : ErrorState(
                                        title: words.chatLoadFailedTitle,
                                        message: words.eventLoadFailedMessage,
                                        retrying: retrying,
                                        onRetry: onRetry,
                                      ),
                              ),
                          onRetry: () => _retryLoad(groupId, crew),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (hasContent && !readOnly)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight:
                        room.maxHeight * ChatReplyAmounts.composerMaxShare,
                  ),
                  child: ChatComposer(
                    maxLength: limits?.messageMaxLength,
                    maxBoxHeight:
                        room.maxHeight * ComponentAmounts.chatBoxMaxShare,
                    onSend: _send,
                    replyTo: _replyTarget(words, crew?.value),
                    onStopReply: () => setState(() => _replyTo = null),
                    people: ref.watch(chatPeopleProvider(_room)),
                    leading: _addButton(words, online: online),
                    startWith: _offered,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// [child] as the chat on screen, so a push about it shows no banner
  /// (`showingChatProvider`, `showingCrewChatProvider`). While a crew chat
  /// shows, its group's limits are kept current too
  /// (`liveGroupLimitsProvider`): they say how long it keeps a message.
  Widget _onScreen({required Widget child}) => switch (_room) {
    EventChatRoom(:final eventId) => WhileShown(
      listen: showingChatProvider(eventId),
      child: child,
    ),
    GroupChatRoom(:final groupId) => WhileShown(
      listen: showingCrewChatProvider(groupId),
      child: WhileShown(listen: liveGroupLimitsProvider(groupId), child: child),
    ),
  };

  /// What this crew chat's group keeps, or null for an event's chat and
  /// while its limits aren't read.
  CrewChatKeep? _crewKeep({bool watch = false}) => switch (_room) {
    EventChatRoom() => null,
    GroupChatRoom(:final groupId) =>
      (watch
              ? ref.watch(groupLimitsProvider(groupId))
              : ref.read(groupLimitsProvider(groupId)))
          .value
          ?.crewChat,
  };

  /// Whether this crew chat's group had Rounds+ when the phone last
  /// asked: what the words go by until its limits are read, so a kept
  /// chat opened offline doesn't say it clears (`groupHasPlusProvider`).
  bool _remembersPlus() => switch (_room) {
    EventChatRoom() => false,
    GroupChatRoom(:final groupId) =>
      ref.watch(groupHasPlusProvider(groupId)).value ?? false,
  };

  /// When a renewal unlocks a crew chat's older messages they can be read
  /// again: the page before the oldest showing is asked for, and what
  /// comes fades in (Motion 75 · Longer polls, older messages). What the
  /// reader was reading doesn't move.
  void _followLocks() {
    final room = _room;
    if (room is! GroupChatRoom) return;
    ref.listen(groupLimitsProvider(room.groupId), (before, now) {
      final wasLocked = before?.value?.crewChat.lockedBefore != null;
      if (!wasLocked || now.value?.crewChat.lockedBefore != null) return;
      setState(() {
        _unlocked = true;
        _oldestReadId = null;
      });
      // Once the thread has heard it too, and will read older again.
      scheduleMicrotask(() {
        if (mounted) unawaited(_older());
      });
    });
  }

  /// Reads the page before the oldest message showing, as the thread asks
  /// when the reader nears it, and notes when there was none: that
  /// message is then the oldest there is to read.
  Future<bool> _older() async {
    if (_readingOlder) return true;
    final thread = ref.read(chatThreadProvider(_room).notifier);
    // Only of a thread that has been read and isn't being read again.
    String? oldest() {
      final state = ref.read(chatThreadProvider(_room));
      if (state.working || state.failed) return null;
      return state.thread?.messages.firstOrNull?.id;
    }

    final before = oldest();
    _readingOlder = true;
    final bool read;
    try {
      read = await thread.loadOlder();
    } finally {
      _readingOlder = false;
    }
    if (!mounted || !read || before == null) return read;
    if (oldest() == before && _oldestReadId != before) {
      setState(() => _oldestReadId = before);
    }
    return read;
  }

  /// The line where a lapsed group's locked messages start
  /// (V2CrewChatLocked), over the oldest message there is to read once the
  /// reader has got to it; null in a chat that has never shown it. Once
  /// nothing is locked it folds away.
  Widget? _lockedLine({
    required CrewChatKeep? keep,
    required ChatThread thread,
    required bool hidSome,
    required PhoneTimeZone zone,
  }) {
    final room = _room;
    if (room is! GroupChatRoom) return null;
    final clearsAt = keep?.lockedBefore == null ? null : keep?.clearsAt;
    final oldest = thread.messages.firstOrNull?.id;
    final shows =
        clearsAt != null &&
        (hidSome || oldest == null || oldest == _oldestReadId);
    if (shows) _lockedUntil = zone.wallClock(clearsAt);
    final day = _lockedUntil;
    if (day == null) return null;
    return Unfold(
      open: shows,
      child: ChatLockedLine(
        day: day,
        onTap: () => openRoundsPlus(context, ref, room.groupId),
      ),
    );
  }

  Widget _thread(
    BuildContext context, {
    required ChatThread thread,
    required bool past,
    required CrewGroup crew,
    required CrewChatKeep? keep,
    required bool kept,
    required PhoneTimeZone zone,
    required DateTime now,
    required bool readOnly,
  }) {
    final words = AppLocalizations.of(context);
    final viewerId = ref.watch(currentPersonProvider)?.id;
    final outbox = ref.watch(chatOutboxControllerProvider);
    // A message the group has locked since it was read is not shown.
    final messages = keep?.lockedBefore == null
        ? thread.messages
        : [
            for (final message in thread.messages)
              if (!keep!.locks(message.sentAt)) message,
          ];
    final lockedLine = _lockedLine(
      keep: keep,
      thread: thread,
      hidSome: messages.length != thread.messages.length,
      zone: zone,
    );
    final empty = _eventId == null
        ? CrewChatEmpty(
            groupName: crew.name,
            kept: kept,
            faces: [
              for (final member in crew.members)
                if (member.id != viewerId)
                  (
                    name: member.firstName,
                    color: AvatarColor.forPerson(member.id),
                    photo: null,
                    id: member.id,
                  ),
            ],
            onAskWhosFree: askWhosFree,
          )
        : EmptyState(
            title: words.chatEmptyTitle,
            message: words.chatEmptyMessage(crew.name),
          );
    final rows = chatRows(
      messages: messages,
      reported: thread.reported,
      firstUnreadId: thread.firstUnreadId,
      // What waits to be sent comes after the newest message.
      waiting: past ? const [] : outbox.inChat(_room, viewerId),
      sending: outbox.sending,
      viewerId: viewerId,
      zone: zone,
    );
    ChatSender senderOf(String authorId) {
      final member = crew.member(authorId);
      return member == null
          ? (name: words.santaSomeoneWhoLeft, color: AvatarColor.lavender)
          : (name: member.firstName, color: AvatarColor.forPerson(member.id));
    }

    final place = _place..arrive(context);
    final view = ChatThreadView(
      rows: rows,
      scroll: place.scroll,
      openOn: place.foundId,
      past: past,
      onNearNewest: () =>
          ref.read(chatThreadProvider(_room).notifier).loadNewer(),
      onToNewest: () => unawaited(_goNewest()),
      senderOf: senderOf,
      viewerId: viewerId,
      zone: zone,
      today: zone.dayOf(now),
      // With every message locked, the line sits over the empty chat.
      empty: lockedLine == null
          ? AppCenteredBody(child: empty)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ContentMargins(child: lockedLine),
                Expanded(child: AppCenteredBody(child: empty)),
              ],
            ),
      top: lockedLine,
      olderFadeIn: _unlocked,
      wrap: (row, bubble) {
        final message = row.message;
        if (message == null) return bubble;
        final thread = ref.read(chatThreadProvider(_room).notifier);
        return ChatHeldMessage(
          room: _room,
          message: message,
          own: row.own,
          tail: row.endsRun,
          viewerId: viewerId,
          senderOf: senderOf,
          onDeleted: () => unawaited(thread.refresh()),
          onReported: () => unawaited(thread.refresh()),
          onReply: onReply,
          child: ChatJumpGlow(
            jump: place.jump,
            messageId: message.id,
            own: row.own,
            tail: row.endsRun,
            child: bubble,
          ),
        );
      },
      card: (row) => ChatCardView(
        row: row,
        crew: crew,
        viewerId: viewerId,
        zone: zone,
        today: zone.dayOf(now),
        senderOf: senderOf,
        onReply: onReply,
        onChanged: () =>
            unawaited(ref.read(chatThreadProvider(_room).notifier).refresh()),
        toNewest: () => unawaited(_toNewest()),
      ),
      onRetry: _retry,
      onNearOldest: _older,
      jump: place.jump,
      // A chat nothing can be posted to has nothing to reply with.
      onReply: readOnly ? null : onReply,
      onJump: _jumpTo,
    );
    return widget.foundId == null
        ? view
        : ChatPlaceFade(place: place, child: view);
  }

  /// The magnifying glass, in a crew chat whose group has search; null
  /// otherwise. In the crew chat a search result opened it goes back to
  /// that search, rather than open a second one over it.
  Widget? _glass(AppLocalizations words) => switch (_room) {
    GroupChatRoom(:final groupId) when hasSearch(ref, groupId) =>
      widget.foundId == null
          ? SearchGlass(groupId: groupId, from: SearchFrom.crewChat)
          : AppIconButton(
              icon: AppIcons.search,
              semanticLabel: words.searchGlass,
              onPressed: _back,
            ),
    _ => null,
  };

  /// Down to the newest message, as when something was posted: gliding, or
  /// from the past, where it isn't loaded, by [_goNewest].
  Future<void> _toNewest() async {
    if (_past) return _goNewest();
    await _place.scroll.toNewest(context);
  }

  /// The round arrow (V2SearchFoundCrew): the chat crossfades to its
  /// newest messages, read first when they aren't loaded. When they can't
  /// be, it stays where it is and a toast offers to try again.
  Future<void> _goNewest() async {
    if (_goingNewest) return;
    _goingNewest = true;
    final bool shown;
    try {
      shown = await ref.read(chatThreadProvider(_room).notifier).showNewest();
    } finally {
      _goingNewest = false;
    }
    if (!mounted) return;
    if (!shown) {
      ToastHost.maybeOf(context)?.show(
        AppToastMessage.problem(
          AppLocalizations.of(context).chatLoadFailedTitle,
          onRetry: () => unawaited(_goNewest()),
        ),
      );
      return;
    }
    setState(() {
      _left.add(_place);
      _place = ChatPlace();
    });
  }

  /// Reply on [message], from a swipe or the hold menu: the reply bar
  /// rises over the message box, and the keyboard comes up.
  void onReply(ChatMessage message) {
    if (!mounted) return;
    setState(() => _replyTo = message);
  }

  /// The reply bar's message, named as the thread names its sender.
  ChatReplyTarget? _replyTarget(AppLocalizations words, CrewGroup? crew) {
    final message = _replyTo;
    if (message == null) return null;
    final authorId = message.authorId;
    final yours =
        authorId != null && authorId == ref.read(currentPersonProvider)?.id;
    return ChatReplyTarget(
      messageId: message.id,
      name:
          (authorId == null ? null : crew?.member(authorId)?.firstName) ??
          words.santaSomeoneWhoLeft,
      yours: yours,
      firstLine: ChatQuoteShown(message).lineIn(words),
    );
  }

  /// Takes the thread to a quote's original, reading back to it first
  /// when it is older than what is loaded.
  void _jumpTo(String messageId) {
    List<ChatMessage> messages() =>
        ref.read(chatThreadProvider(_room)).thread?.messages ?? const [];
    unawaited(
      _place.jump.go(
        messageId,
        loaded: (id) => messages().any((message) => message.id == id),
        loadOlder: _older,
        oldestId: () => messages().firstOrNull?.id,
      ),
    );
  }

  /// Sends what was typed, answering the reply bar's message and naming
  /// whom it mentions: it shows at once, the bar folds away, and the
  /// thread goes back to the newest message to show it.
  Future<void> _send(String body, List<String> mentions) async {
    final replyToId = _replyTo?.id;
    setState(() => _replyTo = null);
    unawaited(_toNewest());
    final result = await ref
        .read(chatOutboxControllerProvider.notifier)
        .write(_room, body, replyToId: replyToId, mentions: mentions);
    _said(result, retry: null);
  }

  /// Tries a failed message again, with its same client id.
  Future<void> _retry(ChatTextRow row) async {
    final entry = row.entry;
    if (entry == null) return;
    final result = await ref
        .read(chatOutboxControllerProvider.notifier)
        .attempt(entry.clientId);
    _said(result, retry: () => unawaited(_retry(row)));
  }

  void _said(ChatSendResult? result, {required VoidCallback? retry}) {
    if (!mounted) return;
    sayChatSendResult(
      result,
      toasts: ToastHost.maybeOf(context),
      words: AppLocalizations.of(context),
      onCancelled: () {
        setState(() => _refusedAsCancelled = true);
        _readEventAgain();
      },
      reload: _reload,
      retry: retry ?? _reload,
    );
  }

  void _reload() {
    _readEventAgain();
    unawaited(ref.read(chatThreadProvider(_room).notifier).refresh());
  }

  /// The bell: mutes or unmutes at once, and says so if the server
  /// didn't take it, the bell back as it was.
  Future<void> _mute(bool muted) async {
    final saved = await ref
        .read(chatThreadProvider(_room).notifier)
        .setMuted(muted);
    if (saved || !mounted) return;
    final words = AppLocalizations.of(context);
    ToastHost.maybeOf(context)?.show(
      AppToastMessage.problem(
        muted ? words.chatMuteFailed : words.chatUnmuteFailed,
        onRetry: () => unawaited(_mute(muted)),
      ),
    );
  }

  /// Whatever isn't here yet: what failed, or what ran too long.
  void _retryLoad(String? groupId, AsyncValue<CrewGroup>? crew) {
    if (ref.read(chatThreadProvider(_room)).thread == null) {
      ref.read(chatThreadProvider(_room).notifier).retry();
    }
    if (_eventId case final eventId?
        when !ref.read(eventDetailProvider(eventId)).hasValue) {
      ref.invalidate(eventDetailProvider(eventId));
    }
    if (groupId != null && !(crew?.hasValue ?? false)) {
      ref.invalidate(crewGroupProvider(groupId));
    }
  }

  /// Back to the page under the chat, or, opened from a push with nothing
  /// under it, to the event page in its tab, or for a crew chat the Crew
  /// tab.
  void _back() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else if (_eventId case final eventId?) {
      context.go(AppRoutes.eventOn(_tabRoot(), eventId));
    } else {
      context.go(AppRoutes.crew);
    }
  }

  /// "Ask who's free", under an empty crew chat (V2CrewChatEmpty, With
  /// headcount) and in the + menu (V2ChatAddMenu): opens the Ask who's
  /// free sheet (V2HeadcountAsk). Null in an event chat, which has no
  /// headcount (Not yet).
  VoidCallback? get askWhosFree => switch (_room) {
    GroupChatRoom(:final groupId) => () => unawaited(_askWhosFree(groupId)),
    EventChatRoom() => null,
  };

  /// The Ask who's free sheet. Once the card is made the thread reads
  /// again and goes to the newest, where the card unfolds out of the
  /// message box (Motion 42).
  Future<void> _askWhosFree(String groupId) async {
    final crew = ref.read(crewGroupProvider(groupId)).value;
    if (crew == null) return;
    final card = await showAskHeadcountSheet(
      context,
      groupId: groupId,
      groupName: crew.name,
    );
    if (card == null || !mounted) return;
    unawaited(_toNewest());
    await ref.read(chatThreadProvider(_room).notifier).heard();
  }

  /// Poll, in the + menu of either chat (V2ChatAddMenu): opens New poll
  /// (V2PollAsk). Once the poll is made the thread reads again and goes to
  /// the newest, where its card unfolds out of the message box (Motion
  /// 42).
  Future<void> _startPoll() async {
    final pollId = await showChatPollSheet(context, room: _room);
    if (pollId == null || !mounted) return;
    unawaited(_toNewest());
    await ref.read(chatThreadProvider(_room).notifier).heard();
  }

  /// Make an event or Start a date poll, in a crew chat's + (V2ChatAddMenu,
  /// Crew chat; Caleb, Dec 16, 2026): opens its form for the crew. Once it
  /// is made the thread reads again and goes to the newest, where its card
  /// lands.
  Future<void> _startInCrew(String groupId, ChatMade made) async {
    final started = await startInCrewChat(
      context,
      groupId: groupId,
      made: made,
    );
    if (!started || !mounted) return;
    unawaited(_toNewest());
    await ref.read(chatThreadProvider(_room).notifier).heard();
  }

  /// The + beside the message box (V2ChatAddMenu), dimmed offline; none
  /// while the room offers nothing to add.
  Widget? _addButton(AppLocalizations words, {required bool online}) {
    final crew = switch (_room) {
      GroupChatRoom(:final groupId) => groupId,
      EventChatRoom() => null,
    };
    final items = chatAddItems(
      words,
      room: _room,
      onPoll: () => unawaited(_startPoll()),
      onAskWhosFree: askWhosFree,
      onMakeEvent: crew == null
          ? null
          : () => unawaited(_startInCrew(crew, ChatMade.event)),
      onStartDatePoll: crew == null
          ? null
          : () => unawaited(_startInCrew(crew, ChatMade.poll)),
    );
    if (items.isEmpty) return null;
    return ChatAddButton(items: items, enabled: online);
  }

  /// Reads the chat's event again, when it has one.
  void _readEventAgain() {
    if (_eventId case final eventId?) {
      ref.invalidate(eventDetailProvider(eventId));
    }
  }

  /// The tab the chat was opened from: Events, or else Home.
  String _tabRoot() {
    final path = GoRouter.of(
      context,
    ).routerDelegate.currentConfiguration.uri.path;
    return path.startsWith(AppRoutes.events)
        ? AppRoutes.events
        : AppRoutes.home;
  }

  String _tabTitle(AppLocalizations words) =>
      _tabRoot() == AppRoutes.events ? words.tabEvents : words.tabHome;

  /// No such event, or one the person can't see: trying again can't help.
  static bool _isNotFound(Object? error) =>
      error is EventsFailure &&
      (error.problem == EventsProblem.notFound ||
          error.problem == EventsProblem.notAMember);
}
