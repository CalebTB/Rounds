import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The host's More menu (MvpEventMenu): a sheet with the event's [title]
/// and [subtitle], "Sat, Nov 28 · You're hosting" (`EventWhenWords`), in
/// its header, and one action tile, Edit event (Sprint 2, decision 11).
/// Copy invite link, Add to calendar and Cancel event wait for their
/// sprints.
///
/// Edit event closes the sheet, then calls [onEdit].
Future<void> showEventHostMenu(
  BuildContext context, {
  required String title,
  required String subtitle,
  required VoidCallback onEdit,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<void>(
    context: context,
    title: title,
    subtitle: subtitle,
    builder: (sheet) => AppSheetActions(
      actions: [
        AppSheetAction(
          label: strings.eventMenuEdit,
          icon: AppIcons.edit,
          onTap: () {
            Navigator.of(sheet).pop();
            onEdit();
          },
        ),
      ],
    ),
  );
}
