import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'event_navigation.dart';

/// The "+" in the top bar of Home and the Events tab (MvpHome, MvpEvents,
/// `aria-label="New event"`): it opens Create event.
class NewEventButton extends StatelessWidget {
  const NewEventButton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppIconButton(
      icon: AppIcons.plus,
      semanticLabel: AppLocalizations.of(context).eventsNewEvent,
      onPressed: () => openNewEvent(context),
    );
  }
}
