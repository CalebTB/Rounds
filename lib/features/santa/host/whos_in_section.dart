import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../nudge/nudge_providers.dart';
import '../../nudge/nudge_slot.dart';
import 'santa_host_people.dart';

/// Host setup's "Who's in" (MvpSantaHost): a group whose first row is the
/// faces of everyone in and "7 are in", then a row for each person who
/// hasn't answered, "Alex hasn't answered", with their face, and with
/// [nudges] Nudge at its end (`NudgeSlot`), as the board draws it: never
/// on the host's own row. Pushes brought it (Sprint 6; Sprint 3, decision
/// 9).
class WhosInSection extends StatelessWidget {
  const WhosInSection({
    super.key,
    required this.joinedIds,
    required this.unansweredIds,
    required this.people,
    this.nudges,
    required this.onStale,
  });

  final List<String> joinedIds;
  final List<String> unansweredIds;
  final SantaHostPeople people;

  /// What a Nudge here is about, or null when nobody may be nudged: the
  /// event is cancelled or over, or hasn't loaded.
  final NudgeTopic? nudges;

  /// Reads the Secret Santa again, when a nudge found it out of date.
  final VoidCallback onStale;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final topic = nudges;
    final count = strings.santaHostInCount(joinedIds.length);
    return AppListGroup(
      label: strings.santaHostWhosIn,
      children: [
        if (joinedIds.isEmpty)
          AppListRow(title: count)
        else
          _FaceRow(
            strong: true,
            words: count,
            face: AppAvatarStack(
              people: [for (final id in joinedIds) people.faceOf(id)],
              semanticLabel: count,
            ),
          ),
        for (final id in unansweredIds)
          _FaceRow(
            words: people.isYou(id)
                ? strings.santaHostYouNotAnswered
                : strings.santaHostNotAnswered(people.nameOf(id)),
            face: AppAvatar(
              name: people.faceOf(id).name,
              color: people.faceOf(id).color,
              personId: id,
            ),
            nudge: topic == null || people.isYou(id)
                ? null
                : NudgeSlot(
                    topic: topic,
                    personId: id,
                    name: people.nameOf(id),
                    onStale: onStale,
                  ),
          ),
      ],
    );
  }
}

/// A row of Who's in, laid out as a list row is: [face] leads, `space-3`
/// before [words]. Once a word of [words] would no longer fit beside it,
/// at the largest text on a small phone, the face sits over the words
/// instead, as Home's "3 friends joined" does, so no word breaks. A
/// [nudge] ends the row, `space-3` after the words, and goes under them
/// as a list row's trailing part does. The hairline above a row after the
/// first starts where its words do.
class _FaceRow extends StatelessWidget {
  const _FaceRow({
    required this.face,
    required this.words,
    this.strong = false,
    this.nudge,
  });

  final Widget face;
  final String words;
  final Widget? nudge;

  /// `body-strong` for the count, `body` for a person.
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      words,
      style: (strong ? AppTextStyles.bodyStrong : AppTextStyles.body).copyWith(
        color: context.colors.text,
      ),
    );
    final end = nudge;
    final led = TextAndEnd(
      endLeads: true,
      endMaxShare: null,
      underGap: AppSpacing.space2,
      end: ExcludeSemantics(child: face),
      text: text,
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
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: end == null ? led : TextAndEnd(text: led, end: end),
          ),
        ),
      ),
    );
  }
}
