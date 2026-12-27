import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/limits_providers.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/button/fold_line.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat/chat_people.dart';
import '../chat/chat_room.dart';
import '../crew/crew_group.dart';
import 'chat_poll.dart';
import 'chat_poll_failure.dart';
import 'chat_poll_more.dart';
import 'chat_poll_providers.dart';
import 'chat_poll_words.dart';

/// A poll in a chat, either an event's or a crew's (V2PollCard; Chat
/// piece 2, Builds 17 and 18): "You asked" or "Priya asked" and when, the
/// question in `title-2`, "Pick one" or "Pick any", then each choice with
/// its faces, its count and a bar for its share of the votes, and "6 of
/// 12 voted", where 12 is everyone who can read the chat.
///
/// Tapping a choice votes (Motion 5), tapping it again takes the vote
/// back, and in a one-pick poll tapping another moves it, with a light
/// haptic each time; a friend's vote lands live (Motion 42,
/// `ChatCardChoice`). Offline the choices are dimmed and do nothing. A
/// vote that didn't go through goes back and says so, with Retry.
///
/// A poll with more choices than a free group's poll takes (`app_config`'s
/// `poll_choices_max_count`, six) shows that many, in the order they were
/// written, then "and 6 more choices", which opens the rest in place, and
/// "Show fewer", which folds them away (V2PollCardTwelve,
/// V2PollCardTwelveOpen; limits-1, Builds 5 and Motion 75). It opens
/// folded each time it comes into view, unless it was left open.
///
/// Closed, it reads "Closed. Pumpkin won.", names each choice that tied,
/// or "Closed. No votes.", takes no votes and shows at `closedOpacity`. A
/// poll the reader can't read (its asker blocked, or gone) shows nothing.
class ChatPollView extends ConsumerStatefulWidget {
  const ChatPollView({
    super.key,
    required this.pollId,
    required this.room,
    required this.crew,
    required this.askerId,
    required this.viewerId,
    required this.time,
  });

  final String pollId;

  /// The chat it is in.
  final ChatRoom room;

  /// The group whose chat it is: its members' names and faces.
  final CrewGroup crew;
  final String? askerId;
  final String? viewerId;

  /// When it was asked, as the thread words a time.
  final String time;

  @override
  ConsumerState<ChatPollView> createState() => _ChatPollViewState();
}

class _ChatPollViewState extends ConsumerState<ChatPollView>
    with AutomaticKeepAliveClientMixin {
  /// Whether a long poll's choices past the first six show.
  bool _open = false;

  ChatPollKey get _key => (room: widget.room, pollId: widget.pollId);

  /// An opened poll stays open while the reader scrolls away and back.
  @override
  bool get wantKeepAlive => _open;

  void _toggle() {
    setState(() => _open = !_open);
    updateKeepAlive();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final room = widget.room;
    final crew = widget.crew;
    final viewerId = widget.viewerId;
    final words = AppLocalizations.of(context);
    final c = context.colors;
    final state = ref.watch(chatPollProvider(_key));
    final asker = widget.askerId;
    final name = asker != null && asker == viewerId
        ? words.chatYou
        : (asker == null ? null : crew.member(asker)?.firstName) ??
              words.santaSomeoneWhoLeft;
    ChatCardFrame frame({
      String? title,
      String? detail,
      List<Widget> rows = const [],
      List<Widget> footer = const [],
      bool closed = false,
    }) => ChatCardFrame(
      icon: AppIcons.chatPoll,
      tile: c.coralTint,
      tileInk: c.coralInk,
      asker: words.chatPollAsked(name),
      time: widget.time,
      title: title,
      detail: detail,
      rows: rows,
      footer: footer,
      closed: closed,
    );
    final poll = state.value;
    if (poll == null) {
      if (state.error case ChatPollFailure(problem: ChatPollProblem.notFound)) {
        return const SizedBox.shrink();
      }
      // While it is read, the card holds its place with who asked.
      return frame(
        footer: [
          if (state.hasError)
            _Failed(onRetry: () => ref.invalidate(chatPollProvider(_key))),
        ],
      );
    }
    final online = ref.watch(isOnlineProvider).value ?? true;
    final closed = poll.isClosed;
    final mine = poll.picksOf(viewerId);
    final everyone = ref.watch(chatPeopleProvider(room)).length + 1;
    final total = everyone > poll.voterCount ? everyone : poll.voterCount;
    final votes = poll.voteCount;
    // A free group's most choices: a longer poll folds past them.
    final fold = ref.watch(chatPollLimitsProvider).value?.choicesMaxCount;
    final folds = fold != null && poll.choices.length > fold;
    final shown = folds ? poll.choices.sublist(0, fold) : poll.choices;
    final rest = folds ? poll.choices.sublist(fold) : const <ChatPollChoice>[];
    ChatCardChoice row(ChatPollChoice choice) => ChatCardChoice(
      key: ValueKey(choice.id),
      label: choice.label,
      count: poll.countOf(choice.id),
      share: votes == 0 ? 0 : poll.countOf(choice.id) / votes,
      faces: [
        for (final id in poll.idsOf(choice.id))
          (
            name: crew.member(id)?.firstName ?? words.santaSomeoneWhoLeft,
            color: AvatarColor.forPerson(id),
            photo: null,
            id: id,
          ),
      ],
      picked: mine.contains(choice.id),
      enabled: online || closed,
      onTap: closed ? null : () => unawaited(_tap(context, ref, choice)),
      semanticLabel: mine.contains(choice.id)
          ? words.chatPollRowYours(choice.label, poll.countOf(choice.id))
          : words.chatPollRow(choice.label, poll.countOf(choice.id)),
    );
    return frame(
      title: poll.question,
      detail: words.chatPollHow(poll),
      closed: closed,
      rows: [
        if (rest.isEmpty)
          ...shown.map(row)
        else ...[
          ...shown.take(shown.length - 1).map(row),
          // The rest hangs under the sixth, with its own room above it,
          // so that folded it leaves no gap.
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              row(shown.last),
              ChatPollMore(open: _open, rows: rest.map(row).toList()),
            ],
          ),
          FoldLine(
            label: _open
                ? words.limitsShowFewer
                : words.limitsPollMoreChoices(rest.length),
            open: _open,
            onTap: _toggle,
          ),
        ],
      ],
      footer: [
        Text(
          closed
              ? words.chatPollResult(poll)
              : words.chatPollVoted(poll.voterCount, total),
          style: AppTextStyles.footnote.copyWith(color: c.textMuted),
        ),
      ],
    );
  }

  Future<void> _tap(
    BuildContext context,
    WidgetRef ref,
    ChatPollChoice choice,
  ) async {
    unawaited(HapticFeedback.lightImpact());
    final toasts = ToastHost.maybeOf(context);
    final failed = AppLocalizations.of(context).chatPollVoteFailed;
    final problem = await ref
        .read(chatPollProvider(_key).notifier)
        .tap(choice.id);
    // Closed meanwhile, or gone: the card, read again, shows it.
    if (problem != ChatPollProblem.unreachable) return;
    toasts?.show(
      AppToastMessage.problem(
        failed,
        onRetry: () {
          if (context.mounted) unawaited(_tap(context, ref, choice));
        },
      ),
    );
  }
}

/// In place of the choices when the poll couldn't be read.
class _Failed extends StatelessWidget {
  const _Failed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        Text(
          words.chatPollLoadFailed,
          style: AppTextStyles.footnote.copyWith(
            color: context.colors.textMuted,
          ),
        ),
        AppButton(
          label: words.errorStateTryAgain,
          size: AppButtonSize.small,
          tone: AppButtonTone.secondary,
          onPressed: onRetry,
        ),
      ],
    );
  }
}
