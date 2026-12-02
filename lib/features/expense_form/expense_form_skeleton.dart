import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/money_words.dart';
import 'split_person.dart';
import 'split_tile.dart';

/// Add expense while who can be in, the event or the cost is read
/// (Loading README, Skeleton): the form's parts as `fill` blocks in their
/// places, shown only once the wait passes the quiet start. Screen readers
/// hear "Loading the form" once. The blocks pulse together.
///
/// Each block holds the size of its part as it is empty, at the phone's
/// text size (`HeldPlace`), as Edit event's skeleton does, with four
/// people's tiles two per row.
class ExpenseFormSkeleton extends StatelessWidget {
  const ExpenseFormSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          // As the form's own `PinnedActionBody` pads it.
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space4,
            0,
            AppSpacing.space4,
            AppSpacing.space6,
          ),
          sliver: SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSizes.contentMax,
                ),
                child: QuietStart(
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    label: strings.expenseFormLoadingLabel,
                    child: ExcludeSemantics(child: _Parts(strings)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The form's parts, empty, each under a block, spaced as
/// `ExpenseFormView` spaces them.
class _Parts extends StatelessWidget {
  const _Parts(this.strings);

  final AppLocalizations strings;

  static void _nothing() {}

  @override
  Widget build(BuildContext context) {
    final tile = SplitTile(
      person: SplitPerson(
        id: '',
        name: strings.expenseFormYou,
        color: AvatarColor.plum,
      ),
      label: strings.expenseFormYou,
      picked: true,
      onTap: null,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space3),
          child: Column(
            spacing: AppSpacing.space1,
            children: [
              SkeletonText(
                style: AppTextStyles.overline,
                widthFactor: ComponentAmounts.skeletonDetailWidths.first,
              ),
              _Held(
                Text(strings.amountWithCents(0), style: AppTextStyles.amount),
                radius: AppRadii.radiusSm,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space4),
          child: _Held(AppTextField(label: strings.expenseFormNoteLabel)),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space3),
          child: _Held(
            AppListGroup(
              children: [
                AppListRow(
                  kind: AppListRowKind.setting,
                  title: strings.expenseFormEventLabel,
                  trailing: AppRowValue(strings.expenseFormPickAnEvent),
                  onTap: _nothing,
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space5,
            AppSpacing.space1,
            AppSpacing.space2,
          ),
          child: SkeletonText(
            style: AppTextStyles.overline,
            widthFactor: ComponentAmounts.skeletonTitleWidths.first,
          ),
        ),
        AppTileGrid(
          tiles: [
            for (var i = 0; i < 4; i++)
              _Held(tile, radius: AppRadii.radiusPill),
          ],
        ),
      ],
    );
  }
}

/// [part] laid out at its size and not shown, with a block in its place.
class _Held extends StatelessWidget {
  const _Held(this.part, {this.radius = AppRadii.radiusMd});

  final Widget part;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return HeldPlace(
      over: SkeletonBlock(height: double.infinity, radius: radius),
      child: part,
    );
  }
}
