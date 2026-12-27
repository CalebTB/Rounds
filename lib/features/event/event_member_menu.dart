import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// A member's More menu on an event they don't host: the host's sheet
/// (MvpEventMenu) with the event's [title] and [subtitle], "Sat, Nov 28 ·
/// Hosted by Jordan", in its header, and a member's actions, Copy invite
/// link (Sprint 13; the group's link, `copyGroupInviteLink`), Add to
/// calendar and Add expense (Sprint 10), in the same bordered list of
/// rows (`AppSheetActions`; screen build notes, set 3: "a member's More
/// menu … use[s] the same stack", written when the choices were stacked
/// tiles). No board draws it; Copy invite link sits above Add to
/// calendar, as on the host's. In a one-off (Sprint 17) there is no group
/// link to copy and only the host can read the event's own, so a null
/// [onCopyInviteLink] leaves the row out.
///
/// Each action closes the sheet, then calls [onCopyInviteLink],
/// [onAddToCalendar] or [onAddExpense].
Future<void> showEventMemberMenu(
  BuildContext context, {
  required String title,
  required String subtitle,
  required VoidCallback? onCopyInviteLink,
  required VoidCallback onAddToCalendar,
  required VoidCallback onAddExpense,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<void>(
    context: context,
    title: title,
    subtitle: subtitle,
    builder: (sheet) => AppSheetActions(
      actions: [
        if (onCopyInviteLink != null)
          AppSheetAction(
            label: strings.eventMenuCopyInviteLink,
            icon: AppIcons.link,
            onTap: () {
              Navigator.of(sheet).pop();
              onCopyInviteLink();
            },
          ),
        AppSheetAction(
          label: strings.eventMenuAddToCalendar,
          icon: AppIcons.calendar,
          onTap: () {
            Navigator.of(sheet).pop();
            onAddToCalendar();
          },
        ),
        AppSheetAction(
          label: strings.costsMenuAddExpense,
          icon: AppIcons.money,
          onTap: () {
            Navigator.of(sheet).pop();
            onAddExpense();
          },
        ),
      ],
    ),
  );
}
