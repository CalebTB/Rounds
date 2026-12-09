import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../crew/crew_group.dart';

/// Someone in a circle (V2Circle, "In this circle"), as a tile in a grid
/// of two per row: `surface` with the `outline` edge and `radius-md`
/// corners, at least `row-min` tall, `space-2` by `space-3` inside. Their
/// `avatar-sm` face, then [title] ("You" or their first name) in
/// `body-strong` and, for whoever started it, [note] ("Started it") in
/// `footnote`, `text-muted`, each on one line ending in "…".
///
/// It isn't a button: the board draws no tap on it. A screen reader hears
/// the words as one.
class CircleMemberTile extends StatelessWidget {
  const CircleMemberTile({
    super.key,
    required this.member,
    required this.title,
    this.note,
  });

  final CrewMember member;
  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final note = this.note;
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          border: Border.all(color: c.outline),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.space2,
              horizontal: AppSpacing.space3,
            ),
            child: Row(
              spacing: AppSpacing.space3,
              children: [
                ExcludeSemantics(
                  child: AppAvatar(
                    name: member.firstName,
                    color: AvatarColor.forPerson(member.id),
                    personId: member.id,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OneLineText(
                        title,
                        style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                      ),
                      if (note != null)
                        OneLineText(
                          note,
                          style: AppTextStyles.footnote.copyWith(
                            color: c.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
