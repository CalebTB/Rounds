import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';

/// The crew screens' column: the `space-4` side margins, then the content,
/// which stops growing at `content-max` on a wide screen and stays in the
/// middle. The margins sit outside that width, as in `AppCenteredBody` and
/// on Home, so Crew's list, its error state and Home's column are one
/// width.
class CrewWidth extends StatelessWidget {
  const CrewWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
          child: child,
        ),
      ),
    );
  }
}

/// A section's `title-2` heading on the Crew tab ("Members"): `space-6`
/// above, `space-2` below, `space-1` in from the sides (MvpCrew).
class CrewSectionHeading extends StatelessWidget {
  const CrewSectionHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space6,
        AppSpacing.space1,
        AppSpacing.space2,
      ),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: AppTextStyles.title2.copyWith(color: context.colors.text),
        ),
      ),
    );
  }
}
