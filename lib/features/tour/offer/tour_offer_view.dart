import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'tour_offer_picture.dart';

/// What the offer's window holds (V2TourOffer): the small drawing of a
/// tip, then "A quick look around" in `title-2` and the line that names
/// [group] and mentions Settings, in `body`, `text-muted`.
///
/// The drawing is one image to a screen reader, heard as its label.
class TourOfferView extends StatelessWidget {
  const TourOfferView({super.key, required this.group});

  /// The selected group's name.
  final String group;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space4,
      children: [
        Semantics(
          image: true,
          label: strings.tourOfferPictureLabel,
          child: const TourOfferPicture(),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.space1,
          children: [
            Text(
              strings.tourOfferHeading,
              style: AppTextStyles.title2.copyWith(color: c.text),
            ),
            Text(
              strings.tourOfferLine(group),
              style: AppTextStyles.body.copyWith(color: c.textMuted),
            ),
          ],
        ),
      ],
    );
  }
}
