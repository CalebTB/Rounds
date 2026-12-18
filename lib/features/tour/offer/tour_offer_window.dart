import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'tour_offer_view.dart';

/// The tour's offer over the blurred Home (V2TourOffer): the What's new
/// window alone, with no peeks and no dots. On the blur the coral overline
/// "NEW TO ROUNDS" with the compass, "Take the tour" and the X; inside, the
/// drawing of a tip, "A quick look around" and the line naming [group];
/// under it Show me, then a plain Not now (tour-1, Builds 5 and 6).
///
/// Show me calls [onShowMe]. The X, Not now, a tap on the blur, a swipe
/// down and Android's back gesture all close it ([onClose] for the ones
/// drawn here; the route takes the blur and the back gesture).
///
/// At the largest text size the window takes the full width and its words
/// scroll inside it, and on the smallest phone everything scrolls
/// together, as What's new's one card does (`WindowFrame`).
class TourOfferWindow extends StatelessWidget {
  const TourOfferWindow({
    super.key,
    required this.group,
    required this.onShowMe,
    required this.onClose,
  });

  /// The selected group's name.
  final String group;
  final VoidCallback onShowMe;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return WindowFrame(
      onClose: onClose,
      heading: WindowHeading(
        overline: strings.tourOfferOverline(AppConfig.appName).toUpperCase(),
        overlineIcon: AppIcons.compass,
        title: strings.tourOfferTitle,
        closeLabel: strings.tourOfferNotNow,
        onClose: onClose,
      ),
      body: (context, fit) => WindowDeck(
        count: 1,
        index: 0,
        onIndex: (_) {},
        inset: fit.inset,
        peeks: fit.peeks,
        fills: fit.fills,
        windowLabel: (_) => strings.tourOfferTitle,
        content: (context, _) => TourOfferView(group: group),
      ),
      footer: (context, fit) => WindowButtons(
        label: strings.tourOfferShowMe,
        onPressed: onShowMe,
        secondLabel: strings.tourOfferNotNow,
        onSecond: onClose,
      ),
    );
  }
}
