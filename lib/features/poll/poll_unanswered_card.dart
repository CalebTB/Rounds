import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../nudge/nudge_kind.dart';
import '../nudge/nudge_slot.dart';
import 'poll_view.dart';

/// The host's list of friends who haven't voted on any day (MvpPollHost):
/// their face at `avatar-sm`, "Alex hasn't answered", "Asked 2 days ago"
/// (Caleb's decision 5), and Nudge (`NudgeSlot`, `NudgeKind.poll`; Motion
/// 12 · Nudge). Only the host sees it.
class PollUnansweredCard extends StatelessWidget {
  const PollUnansweredCard({
    super.key,
    required this.eventId,
    required this.unanswered,
    required this.onStale,
  });

  final String eventId;
  final List<PollUnanswered> unanswered;

  /// Reads the poll again, when a nudge found it out of date.
  final VoidCallback onStale;

  @override
  Widget build(BuildContext context) {
    return AppListGroup(
      children: [
        for (final (:member, :askedDaysAgo) in unanswered)
          _UnansweredRow(
            key: ValueKey(member.id),
            eventId: eventId,
            member: member,
            askedDaysAgo: askedDaysAgo,
            onStale: onStale,
          ),
      ],
    );
  }
}

/// One friend's row, laid out as a list row (ListRow README: at least
/// `row-min` tall, `space-2` by `space-4` in, `space-3` apart, the hairline
/// after the face). Its title is a sentence, not a name, so it wraps in
/// full at large text sizes rather than lose its end as a name would.
class _UnansweredRow extends StatelessWidget {
  const _UnansweredRow({
    super.key,
    required this.eventId,
    required this.member,
    required this.askedDaysAgo,
    required this.onStale,
  });

  final String eventId;
  final CrewMember member;
  final int askedDaysAgo;
  final VoidCallback onStale;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // "answered" at the largest text on a small phone shrinks the
        // words to fit rather than break (`OneWordFits`).
        OneWordFits(
          strings.pollNotAnswered(member.firstName),
          style: AppTextStyles.bodyStrong.copyWith(color: c.text),
        ),
        Text(
          strings.pollAsked(askedDaysAgo),
          style: AppTextStyles.footnote.copyWith(color: c.textMuted),
        ),
      ],
    );
    return RowHairline(
      hasLeading: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space2,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              AppAvatar(
                name: member.firstName,
                color: AvatarColor.forJoinOrder(member.joinOrder),
                photo: null,
                personId: member.id,
              ),
              Expanded(
                child: TextAndEnd(
                  text: words,
                  end: NudgeSlot(
                    topic: (eventId, NudgeKind.poll),
                    personId: member.id,
                    name: member.firstName,
                    onStale: onStale,
                    // "Nudge" at the boards' width, so "Alex hasn't
                    // answered" stays on one line, as MvpPollHost draws it.
                    keepsWidth: false,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
