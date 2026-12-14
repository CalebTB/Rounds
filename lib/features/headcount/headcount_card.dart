import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../event_form/event_form_words.dart';
import 'headcount.dart';
import 'headcount_answer_words.dart';
import 'headcount_failure.dart';
import 'headcount_providers.dart';

/// A headcount in the crew chat (V2HeadcountCard, V2HeadcountHost; Chat
/// piece 2, Builds 12, 13 and 15): "Priya asked" and when, the question
/// in `title-2`, its day, then In, Maybe and Out, each with its faces, its
/// count and a bar for its share of the group, and "6 of 9 answered",
/// where 9 is the group's members the reader can see ([crew]).
///
/// Tapping a row answers (Motion 5), tapping another changes it, and
/// tapping yours takes it back, with a light haptic each time; a friend's
/// answer lands live (Motion 42, `ChatCardChoice`). Offline the rows are
/// dimmed and do nothing. An answer that didn't go through goes back and
/// says so, with Retry.
///
/// Under the rows, for anyone in the group: Make it an event once someone
/// is In ([onMakeEvent]), dimmed with "Once someone says In, anyone can
/// make it an event." while nobody is. Closed, or made an event the
/// reader can't see (a circle's), it reads "Closed", takes no answers and
/// shows at `closedOpacity` (V2HeadcountDone, Closed without one).
class HeadcountCard extends ConsumerWidget {
  const HeadcountCard({
    super.key,
    required this.headcountId,
    required this.crew,
    required this.askerId,
    required this.viewerId,
    required this.time,
    required this.today,
    required this.onMakeEvent,
  });

  final String headcountId;

  /// The group whose crew chat it is in: its name, and its members' names
  /// and faces.
  final CrewGroup crew;
  final String? askerId;
  final String? viewerId;

  /// When it was asked, as the thread words a time.
  final String time;
  final CalendarDay today;

  /// Make it an event, with the headcount as it shows.
  final ValueChanged<Headcount> onMakeEvent;

  HeadcountKey get _key => (groupId: crew.id, headcountId: headcountId);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = AppLocalizations.of(context);
    final c = context.colors;
    final state = ref.watch(headcountProvider(_key));
    final asker = askerId;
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
      icon: AppIcons.hand,
      tile: c.sunnyTint,
      tileInk: c.sunnyInk,
      asker: words.headcountAsked(name),
      time: time,
      title: title,
      detail: detail,
      rows: rows,
      footer: footer,
      closed: closed,
    );
    final headcount = state.value;
    if (headcount == null) {
      // While it is read, the card holds its place with who asked.
      return frame(
        footer: [
          if (state.hasError)
            _Failed(onRetry: () => ref.invalidate(headcountProvider(_key))),
        ],
      );
    }
    final online = ref.watch(isOnlineProvider).value ?? true;
    final closed = headcount.isClosed;
    final mine = headcount.answerOf(viewerId);
    final total = [
      crew.members.length,
      headcount.answers.length,
      1,
    ].reduce((most, each) => each > most ? each : most);
    final day = headcount.day;
    return frame(
      title: headcount.question,
      detail: day == null
          ? null
          : eventDayWords(words, day, thisYear: today.year),
      closed: closed,
      rows: [
        for (final answer in HeadcountAnswer.values)
          ChatCardChoice(
            key: ValueKey(answer),
            label: words.headcountAnswer(answer),
            count: headcount.countOf(answer),
            share: headcount.countOf(answer) / total,
            faces: [
              for (final id in headcount.idsOf(answer))
                (
                  name: crew.member(id)?.firstName ?? words.santaSomeoneWhoLeft,
                  color: AvatarColor.forPerson(id),
                  photo: null,
                  id: id,
                ),
            ],
            picked: mine == answer,
            enabled: online || closed,
            onTap: closed ? null : () => unawaited(_pick(context, ref, answer)),
            semanticLabel: mine == answer
                ? words.headcountRowYours(
                    words.headcountAnswer(answer),
                    headcount.countOf(answer),
                  )
                : words.headcountRow(
                    words.headcountAnswer(answer),
                    headcount.countOf(answer),
                  ),
          ),
      ],
      footer: [
        Text(
          closed
              ? words.headcountClosed
              : words.headcountAnswered(headcount.answers.length, total),
          style: AppTextStyles.footnote.copyWith(color: c.textMuted),
        ),
        if (!closed) ..._makeEvent(words, c, headcount, online),
      ],
    );
  }

  /// Make it an event and the line under it (V2HeadcountHost).
  List<Widget> _makeEvent(
    AppLocalizations words,
    AppColors c,
    Headcount headcount,
    bool online,
  ) {
    final anyoneIn = headcount.countOf(HeadcountAnswer.yes) > 0;
    return [
      AppButton(
        label: words.headcountMakeEvent,
        icon: AppIcons.calendar,
        onPressed: anyoneIn && online ? () => onMakeEvent(headcount) : null,
      ),
      Text(
        anyoneIn
            ? words.headcountMakeEventAnyone(crew.name)
            : words.headcountMakeEventNobody,
        textAlign: TextAlign.center,
        style: AppTextStyles.footnote.copyWith(color: c.textMuted),
      ),
    ];
  }

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    HeadcountAnswer answer,
  ) async {
    unawaited(HapticFeedback.lightImpact());
    final toasts = ToastHost.maybeOf(context);
    final failed = AppLocalizations.of(context).headcountAnswerFailed;
    final problem = await ref
        .read(headcountProvider(_key).notifier)
        .pick(answer);
    if (problem != HeadcountProblem.unreachable) return;
    toasts?.show(
      AppToastMessage.problem(
        failed,
        onRetry: () {
          if (context.mounted) unawaited(_pick(context, ref, answer));
        },
      ),
    );
  }
}

/// In place of the rows when the headcount couldn't be read.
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
          words.headcountLoadFailed,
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
