import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// A member's More menu on an event they don't host: the host's sheet
/// (MvpEventMenu) with the event's [title] and [subtitle], "Sat, Nov 28 ·
/// Hosted by Jordan", in its header, and the one action a member has, Add
/// to calendar, in the same stack of outlined tiles (screen build notes,
/// set 3: "a member's More menu … use[s] the same stack"). No board draws
/// it. Copy invite link joins it in Sprint 13.
///
/// The action closes the sheet, then calls [onAddToCalendar].
Future<void> showEventMemberMenu(
  BuildContext context, {
  required String title,
  required String subtitle,
  required VoidCallback onAddToCalendar,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<void>(
    context: context,
    title: title,
    subtitle: subtitle,
    builder: (sheet) => AppSheetActions(
      actions: [
        AppSheetAction(
          label: strings.eventMenuAddToCalendar,
          icon: AppIcons.calendar,
          onTap: () {
            Navigator.of(sheet).pop();
            onAddToCalendar();
          },
        ),
      ],
    ),
  );
}
