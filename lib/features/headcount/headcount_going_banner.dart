import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'event_from_headcount.dart';

/// The banner over New event from a headcount (V2CreateFromHeadcount):
/// on `mint-tint` with `radius-md`, the In people's faces, "4 people said
/// In." in `callout-strong`, and "They'll be marked Going. The other 5 get
/// the invite." in `footnote`, both in `mint-ink`.
class HeadcountGoingBanner extends StatelessWidget {
  const HeadcountGoingBanner({super.key, required this.from});

  final EventFromHeadcount from;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final saidIn = words.eventFromHeadcountSaidIn(from.saidIn.length);
    final invite = words.eventFromHeadcountInvite(from.others);
    return Semantics(
      container: true,
      label: '$saidIn $invite',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.mintTint,
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.radiusMd),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space3,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              ChatCardFaces(people: from.saidIn, ring: c.surface),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      saidIn,
                      style: AppTextStyles.calloutStrong.copyWith(
                        color: c.mintInk,
                      ),
                    ),
                    Text(
                      invite,
                      style: AppTextStyles.footnote.copyWith(color: c.mintInk),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
