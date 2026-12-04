import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The bring list while its first load runs, after the quiet wait: the
/// title and its line, then four tiles, two to a row, each holding the
/// place a tile takes at this text size (Loading README).
class BringSkeleton extends StatelessWidget {
  const BringSkeleton({super.key});

  /// The tiles a list shows before it is read.
  static const _tiles = 4;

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
                    AppTileGrid(
                      tiles: [
                        for (var i = 0; i < _tiles; i++)
                          HeldPlace(
                            over: const SkeletonBlock(
                              height: double.infinity,
                              radius: AppRadii.radiusMd,
                            ),
                            child: AppAddTile(
                              label: strings.bringAdd,
                              onTap: () {},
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
