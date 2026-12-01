import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'offered_days.dart';

/// Start a poll while the poll's limits are read (Loading README,
/// Skeleton): the empty form's parts as `fill` blocks in their places,
/// shown only once the wait passes the quiet start. Screen readers hear
/// "Getting the poll ready" once. The blocks pulse together.
///
/// Each block holds the size of its part as it is empty, laid out at the
/// phone's text size (`HeldPlace`), as Edit event's skeleton does.
class PollFormSkeleton extends StatelessWidget {
  const PollFormSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          // As the form's own `PinnedActionBody` pads it.
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space4,
            AppSpacing.space3,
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
                    label: strings.pollFormLoadingLabel,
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

/// The empty form's parts, each under a block, spaced as `PollFormView`
/// spaces them.
class _Parts extends StatelessWidget {
  const _Parts(this.strings);

  final AppLocalizations strings;

  static void _nothing() {}

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Held(AppTextField(label: strings.eventFormNameLabel)),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space5),
          child: _Held(
            OfferedDays(days: const [], onRemove: (_) {}, onAdd: _nothing),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space4),
          child: _Held(
            AppListGroup(
              children: [
                AppListRow(
                  kind: AppListRowKind.setting,
                  title: strings.eventFormTimeLabel,
                  subtitle: strings.pollFormTimeNote,
                  trailing: AppRowValue(strings.eventFormAddATime),
                  onTap: _nothing,
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space4),
          child: _Held(
            AppSummaryField(
              label: strings.eventFormWhereLabel,
              title: null,
              detail: null,
              onTap: _nothing,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space3),
          child: _Held(AppTextField(label: strings.eventFormNoteLabel)),
        ),
      ],
    );
  }
}

/// [part] laid out at its size and not shown, with a `radius-md` block in
/// its place.
class _Held extends StatelessWidget {
  const _Held(this.part);

  final Widget part;

  @override
  Widget build(BuildContext context) {
    return HeldPlace(
      over: const SkeletonBlock(
        height: double.infinity,
        radius: AppRadii.radiusMd,
      ),
      child: part,
    );
  }
}
