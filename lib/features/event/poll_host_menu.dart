import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The host's More menu on a date poll (Sprint 7, Caleb's decision 3): the
/// menu sheet of MvpEventMenu with the poll's [title] and "Picking a day ·
/// You're hosting" in its header, and Cancel event alone, in `danger`. The
/// days and the time can't be edited once the poll is sent, and there is
/// no day to add to a calendar. A member gets no menu on a poll.
///
/// Cancel event closes the sheet, then calls [onCancel].
Future<void> showPollHostMenu(
  BuildContext context, {
  required String title,
  required VoidCallback onCancel,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<void>(
    context: context,
    title: title,
    subtitle: strings.pollMenuSubtitle,
    builder: (sheet) => AppSheetActions(
      actions: [
        AppSheetAction(
          label: strings.eventCancel,
          icon: AppIcons.close,
          destructive: true,
          onTap: () {
            Navigator.of(sheet).pop();
            onCancel();
          },
        ),
      ],
    ),
  );
}
