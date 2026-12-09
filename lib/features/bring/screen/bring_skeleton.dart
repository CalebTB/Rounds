import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../widgets/bring_row.dart';
import '../widgets/bring_tile_look.dart';

/// The bring list while its first load runs, after the quiet wait: the
/// title and its line, then four rows, `space-2` apart, each holding the
/// place a row takes at this text size (Loading README).
class BringSkeleton extends StatelessWidget {
  const BringSkeleton({super.key});

  /// The rows a list shows before it is read.
  static const _rows = 4;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        QuietStart(
          child: Semantics(
            container: true,
            liveRegion: true,
            label: strings.loadingLabel,
            child: ExcludeSemantics(
              child: ContentMargins(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.space1,
                        AppSpacing.space2,
                        AppSpacing.space1,
                        AppSpacing.space4,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.space1,
                        children: [
                          HeldPlace(
                            over: const Align(
                              alignment: AlignmentDirectional.topStart,
                              child: SkeletonText(
                                style: AppTextStyles.title1,
                                widthFactor: 1,
                              ),
                            ),
                            child: Text(
                              strings.bringTitle,
                              style: AppTextStyles.title1,
                            ),
                          ),
                          SkeletonText(
                            style: AppTextStyles.callout,
                            widthFactor:
                                ComponentAmounts.skeletonDetailWidths.last,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.space2,
                      children: [
                        for (var i = 0; i < _rows; i++)
                          HeldPlace(
                            over: const SkeletonBlock(
                              height: double.infinity,
                              radius: AppRadii.radiusMd,
                            ),
                            child: BringRow(
                              label: strings.bringAdd,
                              look: BringTileLook.stillOpen,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
