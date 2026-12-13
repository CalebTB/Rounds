
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../event_form/whos_it_for_row.dart';

/// Make it a round's sheet (V2RoundSheet, Sprint 17), from a finished
/// one-off's Make it a round: "Make it a round" over "Game night at mine ·
/// 6 came", then "Start a group with these 6", which opens New group
/// (V2RoundGroup). The board's second choice, a yearly tradition, is
/// Sprint 19's and isn't offered yet.
///
/// [came] is how many came, the host included.
Future<void> openMakeRound(
  BuildContext context, {
  required String eventId,
  required String title,
  required int came,
}) {
  final strings = AppLocalizations.of(context);
  final router = GoRouter.of(context);
  return showAppSheet<void>(
    context: context,
    title: strings.roundSheetTitle,
    subtitle: strings.roundSheetSubtitle(title, came),
    builder: (sheet) => WhosItForRow(
      mark: const _GroupMark(),
      name: strings.roundSheetGroup(came),
      line: strings.roundSheetGroupLine,
      picked: false,
      first: true,
      last: true,
      onTap: () {
        Navigator.of(sheet).pop();
        router.go(AppRoutes.makeRound(eventId));
      },
    ),
  );
}

/// The group choice's mark: people in `text` on a `surface` square of
/// `avatar-sm` in `radius-xs`, as the board draws it. Decoration.
class _GroupMark extends StatelessWidget {
  const _GroupMark();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: const Size.square(AppSizes.avatarSm),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.radiusXs),
          ),
          child: Center(
            child: AppIcon(
              AppIcons.tabCrew,
              color: c.text,
              size: AppSizes.iconSm,
            ),
          ),
        ),
      ),
    );
  }
}
