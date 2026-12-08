import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';

/// One circle on the Crew tab (V2CircleCrew), as a tile in the Circles
/// grid: `surface` with the `outline` edge and `radius-md` corners, at
/// least `date-tile-lg` tall, `space-3` inside. Its [name] in
/// `body-strong` and "4 people" in `footnote`, `text-muted`, at the top;
/// the `avatar-xs` stack of [people] at the bottom, ringed in `surface`.
///
/// The whole tile opens the circle ([onTap]); a screen reader hears it as
/// one button, the name and the count.
class CircleTile extends StatelessWidget {
  const CircleTile({
    super.key,
    required this.name,
    required this.count,
    required this.people,
    required this.onTap,
  });

  final String name;

  /// How many are in the circle, as it says on the tile.
  final int count;

  /// The faces in the stack, in the circle's order.
  final List<CrewMember> people;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final c = context.colors;
    final countLine = strings.circlePeopleCount(count);
    return Pressable(
      onTap: onTap,
      semanticLabel: '$name, $countLine',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          border: Border.all(color: c.outline),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.dateTileLg),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space3),
            child: ExcludeSemantics(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.space2,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OneWordFits(
                        name,
                        style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                      ),
                      Text(
                        countLine,
                        style: AppTextStyles.footnote.copyWith(
                          color: c.textMuted,
                        ),
                      ),
                    ],
                  ),
                  AppAvatarStack(
                    size: AvatarSize.xs,
                    ring: c.surface,
                    semanticLabel: countLine,
                    people: [
                      for (final person in people)
                        (
                          name: person.firstName,
                          color: AvatarColor.forPerson(person.id),
                          photo: null,
                          id: person.id,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
