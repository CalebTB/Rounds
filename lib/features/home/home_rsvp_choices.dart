import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/rsvp_response.dart';

/// The three RSVP choices inside an event card on Home (MvpHome, Motion
/// 5's Home card): Going, Maybe and Can't on the in-card track
/// (`AppChoice`, `tight`), [picked] your answer showing now, nothing until
/// you answer. [onPicked] saves the pick.
class HomeRsvpChoices extends StatelessWidget {
  const HomeRsvpChoices({
    super.key,
    required this.picked,
    required this.onPicked,
  });

  final RsvpResponse? picked;
  final ValueChanged<RsvpResponse> onPicked;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AppChoice<RsvpResponse>(
      tight: true,
      semanticLabel: strings.eventRsvpLabel,
      picked: picked,
      onPicked: onPicked,
      options: [
        AppChoiceOption(
          value: RsvpResponse.going,
          label: strings.eventRsvpGoing,
        ),
        AppChoiceOption(
          value: RsvpResponse.maybe,
          label: strings.eventRsvpMaybe,
        ),
        AppChoiceOption(value: RsvpResponse.no, label: strings.homeRsvpCant),
      ],
    );
  }
}
