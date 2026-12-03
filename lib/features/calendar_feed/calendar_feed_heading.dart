import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Calendar feed's title, "Calendar feed" in `title-1`, over its line in
/// `callout` and `text-muted` (MvpCalFeed), inset `space-1`, with
/// `space-4` under them. The words are the app's own, so the loading view
/// shows them too.
class CalendarFeedHeading extends StatelessWidget {
  const CalendarFeedHeading({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space2,
            AppSpacing.space1,
            AppSpacing.space1,
          ),
          child: Semantics(
            header: true,
            child: WidestWordFits(
              child: Text(
                strings.calendarFeedTitle,
                style: AppTextStyles.title1.copyWith(color: c.text),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            0,
            AppSpacing.space1,
            AppSpacing.space4,
          ),
          child: Text(
            strings.calendarFeedIntro(AppConfig.appName),
            style: AppTextStyles.callout.copyWith(color: c.textMuted),
          ),
        ),
      ],
    );
  }
}
