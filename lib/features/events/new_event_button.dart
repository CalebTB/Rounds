import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../poll_form/new_event_sheet.dart';
import 'event_navigation.dart';

/// The "+" in the top bar of Home and the Events tab (MvpHome, MvpEvents,
/// `aria-label="New event"`): it opens the New event sheet (MvpNew; Sprint
/// 7), whose Set a date opens Create event and Poll the group Start a
/// poll, each rising as the sheet leaves.
class NewEventButton extends StatelessWidget {
  const NewEventButton({super.key});

  Future<void> _open(BuildContext context) async {
    final way = await showNewEventSheet(context);
    if (way == null || !context.mounted) return;
    switch (way) {
      case NewEventWay.setADate:
        openNewEvent(context);
      case NewEventWay.pollTheGroup:
        openNewPoll(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppIconButton(
      icon: AppIcons.plus,
      semanticLabel: AppLocalizations.of(context).eventsNewEvent,
      onPressed: () => unawaited(_open(context)),
    );
  }
}
