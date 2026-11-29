import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';

/// Who is going, on Home's Up next card (MvpHome): the first three of them
/// (`ComponentAmounts.upNextFaces`), with no "+N", at `avatar-xs`, then "8
/// going" `space-2` after them in `footnote` and
/// `text-muted`. When a word of it would not fit beside the avatars, at
/// large text on a small phone, the words go under them (`TextAndEnd`), as
/// on the new group's card.
///
/// A screen reader hears the count once, from the avatars.
class UpNextGoingLine extends StatelessWidget {
  const UpNextGoingLine({super.key, required this.going});

  /// The group's members going, in the order they answered. Not empty.
  final List<CrewMember> going;

  @override
  Widget build(BuildContext context) {
    final count = AppLocalizations.of(context).eventGoingCount(going.length);
    return TextAndEnd(
      endLeads: true,
      endMaxShare: null,
      beside: AppSpacing.space2,
      text: ExcludeSemantics(
        child: Text(
          count,
          style: AppTextStyles.footnote.copyWith(
            color: context.colors.textMuted,
          ),
        ),
      ),
      end: AppAvatarStack(
        size: AvatarSize.xs,
        semanticLabel: count,
        people: [
          for (final person in going.take(ComponentAmounts.upNextFaces))
            (
              name: person.firstName,
              color: AvatarColor.forJoinOrder(person.joinOrder),
              photo: null,
            ),
        ],
      ),
    );
  }
}
