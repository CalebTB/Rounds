import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';

/// Who is going, on Home's Up next card (MvpHome): the first three of them
/// (`ComponentAmounts.upNextFaces`), with no "+N", at `avatar-xs`, then "8
/// going" `space-2` after them in `footnote` and `text-muted`, [count]
/// with the guests they bring (Sprint 5, "Going with 2 guests counts as
/// 3"). When a word of it would not fit beside the avatars, at
/// large text on a small phone, the words go under them (`TextAndEnd`), as
/// on the new group's card.
///
/// A screen reader hears the count once, from the avatars.
class UpNextGoingLine extends StatelessWidget {
  const UpNextGoingLine({super.key, required this.going, required this.count});

  /// The group's members going, in the order they answered. Not empty.
  final List<CrewMember> going;

  /// Everyone going, guests included (`goingHeadcount`).
  final int count;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context).eventGoingCount(count);
    return TextAndEnd(
      endLeads: true,
      endMaxShare: null,
      beside: AppSpacing.space2,
      text: ExcludeSemantics(
        child: Text(
          words,
          style: AppTextStyles.footnote.copyWith(
            color: context.colors.textMuted,
          ),
        ),
      ),
      end: AppAvatarStack(
        size: AvatarSize.xs,
        semanticLabel: words,
        people: [
          for (final person in going.take(ComponentAmounts.upNextFaces))
            (
              name: person.firstName,
              color: AvatarColor.forJoinOrder(person.joinOrder),
              photo: null,
              id: person.id,
            ),
        ],
      ),
    );
  }
}
