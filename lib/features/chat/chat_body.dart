import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/freshness.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/clock/time_zone_provider.dart';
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
import 'chat_composer.dart';
import 'chat_held_message.dart';
import 'chat_message.dart';
import 'chat_notice_row.dart';
import 'chat_outbox_controller.dart';
import 'chat_providers.dart';
import 'chat_rows.dart';
import 'chat_scroll_controller.dart';
import 'chat_send_words.dart';
import 'chat_skeleton.dart';
import 'chat_thread.dart';
import 'chat_thread_controller.dart';
import 'chat_thread_view.dart';
import 'chat_top_bar.dart';
import 'chat_words.dart';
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
class ChatBody extends ConsumerStatefulWidget {
  const ChatBody({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<ChatBody> createState() => _ChatBodyState();
}

class _ChatBodyState extends ConsumerState<ChatBody> {
  final _scroll = ChatScrollController();

  /// Set when a send was refused because the event is cancelled, before
  /// the event reads as cancelled.
  bool _refusedAsCancelled = false;

  String get _eventId => widget.eventId;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(freshnessProvider);
    final words = AppLocalizations.of(context);
    final state = ref.watch(chatThreadProvider(_eventId));
    final detail = ref.watch(eventDetailProvider(_eventId));
    final groupId = ref.watch(currentGroupIdProvider);
    final crew = groupId == null ? null : ref.watch(crewGroupProvider(groupId));
    final limits = ref.watch(chatLimitsProvider).value;
    final online = ref.watch(isOnlineProvider).value ?? true;
    final zone = ref.watch(phoneTimeZoneProvider);
    final now = ref.watch(clockProvider).now();
    final event = detail.value?.event;
    final thread = state.thread;
    final readOnly = _refusedAsCancelled || (event?.isCancelled ?? false);
    final detailFailed = detail.hasError && !detail.hasValue;
    final crewFailed = crew != null && crew.hasError && !crew.hasValue;
    final hasContent =
        thread != null && event != null && (crew?.hasValue ?? false);

    return WhileShown(
      listen: liveChatProvider(_eventId),
      child: WhileShown(
        listen: showingChatProvider(_eventId),
        child: LayoutBuilder(
          builder: (context, room) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ChatTopBar(
                eventTitle: event?.title,
                muted: thread?.muted ?? false,
                onBack: _back,
                onMute: thread == null ? null : () => _mute(!thread.muted),
              ),
              // At the largest text on a small phone the banner and the
              // notice scroll in their own room, so the thread keeps some.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight:
                      room.maxHeight * ComponentAmounts.chatNoticesMaxShare,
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
                      if (event != null && (thread != null || limits != null))
                        ChatNoticeRow(
                          notice: limits == null || event.isCancelled
                              ? null
                              : words.chatNotice(
                                  endsAt: event.endsAt,
                                  now: now,
                                  keepDays: limits.keepDays,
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
                      detail.isLoading ||
                      (crew?.isLoading ?? false),
                  content: (context) => _thread(
                    context,
                    thread: thread!,
                    crew: crew!.requireValue,
                    zone: zone,
                    now: now,
                  ),
                  loading: (context) => const ChatSkeleton(),
                  failure: (context, {required onRetry, required retrying}) =>
                      AppCenteredBody(
                        child: _isNotFound(detail.error)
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
              if (hasContent && !readOnly)
                ChatComposer(
                  maxLength: limits?.messageMaxLength,
                  maxBoxHeight:
                      room.maxHeight * ComponentAmounts.chatBoxMaxShare,
                  onSend: _send,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thread(
    BuildContext context, {
    required ChatThread thread,
    required CrewGroup crew,
    required PhoneTimeZone zone,
    required DateTime now,
  }) {
    final words = AppLocalizations.of(context);
    final viewerId = ref.watch(currentPersonProvider)?.id;
    final outbox = ref.watch(chatOutboxControllerProvider);
    final rows = chatRows(
      messages: thread.messages,
      reported: thread.reported,
      firstUnreadId: thread.firstUnreadId,
      waiting: outbox.inChat(_eventId, viewerId),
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

    return ChatThreadView(
      rows: rows,
      scroll: _scroll,
      senderOf: senderOf,
      viewerId: viewerId,
      zone: zone,
      today: zone.dayOf(now),
      empty: AppCenteredBody(
        child: EmptyState(
          title: words.chatEmptyTitle,
          message: words.chatEmptyMessage(crew.name),
        ),
      ),
      wrap: (row, bubble) {
        final message = row.message;
        if (message == null) return bubble;
        final thread = ref.read(chatThreadProvider(_eventId).notifier);
        return ChatHeldMessage(
          eventId: _eventId,
          message: message,
          own: row.own,
          tail: row.endsRun,
          viewerId: viewerId,
          senderOf: senderOf,
          onDeleted: () => unawaited(thread.refresh()),
          onReported: () => unawaited(thread.refresh()),
          onReply: onReply,
          child: bubble,
        );
      },
      onRetry: _retry,
      onNearOldest: () =>
          ref.read(chatThreadProvider(_eventId).notifier).loadOlder(),
    );
  }

  /// The hold menu's Reply on [message]. Replies come with chat piece 1's
  /// Part E, which raises the reply bar from here; until then Reply only
  /// closes the menu.
  void onReply(ChatMessage message) {}

  /// Sends what was typed: it shows at once, and the thread goes back to
  /// the newest message to show it.
  Future<void> _send(String body) async {
    unawaited(_scroll.toNewest(context));
    final result = await ref
        .read(chatOutboxControllerProvider.notifier)
        .write(_eventId, body);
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
        ref.invalidate(eventDetailProvider(_eventId));
      },
      reload: _reload,
      retry: retry ?? _reload,
    );
  }

  void _reload() {
    ref.invalidate(eventDetailProvider(_eventId));
    unawaited(ref.read(chatThreadProvider(_eventId).notifier).refresh());
  }

  /// The bell: mutes or unmutes at once, and says so if the server
  /// didn't take it, the bell back as it was.
  Future<void> _mute(bool muted) async {
    final saved = await ref
        .read(chatThreadProvider(_eventId).notifier)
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
    if (ref.read(chatThreadProvider(_eventId)).thread == null) {
      ref.read(chatThreadProvider(_eventId).notifier).retry();
    }
    if (!ref.read(eventDetailProvider(_eventId)).hasValue) {
      ref.invalidate(eventDetailProvider(_eventId));
    }
    if (groupId != null && !(crew?.hasValue ?? false)) {
      ref.invalidate(crewGroupProvider(groupId));
    }
  }

  /// Back to the event page under the chat, or, opened from a push with
  /// nothing under it, to the event page in its tab.
  void _back() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      context.go(AppRoutes.eventOn(_tabRoot(), _eventId));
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
