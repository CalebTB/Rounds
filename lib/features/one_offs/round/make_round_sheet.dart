import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Make it a round's sheet (V2RoundSheet, Sprint 17), from a finished
/// one-off's Make it a round: "Make it a round" over "Game night at mine ·
/// 6 came", then "Start a group with these 6", which opens New group
/// (V2RoundGroup). The one choice is a list of one row (`AppMenuList`;
/// Menus piece 1): the edge and no line, the people icon plain in
/// `text-muted`. The board's second choice, a yearly tradition, is Sprint
/// 19's and isn't offered yet.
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
    builder: (sheet) => AppMenuList(
      children: [
        AppMenuRow(
          icon: AppIcons.tabCrew,
          title: strings.roundSheetGroup(came),
          detail: strings.roundSheetGroupLine,
          // Heard as it was when it borrowed Who's it for's row.
          selected: false,
          onTap: () {
            Navigator.of(sheet).pop();
            router.go(AppRoutes.makeRound(eventId));
          },
        ),
      ],
    ),
  );
}
